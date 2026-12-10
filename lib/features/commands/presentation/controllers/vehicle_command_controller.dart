import 'package:get/get.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/state/view_status.dart';
import '../../../../core/utils/uuid.dart';
import '../../domain/entities/vehicle_command.dart';
import '../../domain/repositories/command_repository.dart';

/// The state of the submission in progress.
enum CommandSubmissionStatus {
  idle,
  submitting,

  /// The command was accepted (it may still wait for approval; see [VehicleCommand.status]).
  sent,

  /// The connection failed or timed out after the request left the app. The command may or may not exist. The user
  /// must resend it with the same key, or discard it, before another command can be submitted.
  uncertain,

  /// The server refused the submission. Nothing was created.
  failed,
}

class _PendingSubmission {
  _PendingSubmission({
    required this.vehicleId,
    required this.request,
    required this.key,
  });

  final String vehicleId;
  final CommandRequest request;

  /// The `Idempotency-Key`. One per user intent: a resend with the same key returns the same request.
  final String key;
}

/// Sensitive vehicle commands and their approvals.
///
/// Safety rules, enforced here and on the server:
/// - one submission per user intent, with one `Idempotency-Key` that is reused for any resend;
/// - a second press while a submission is in flight is ignored;
/// - nothing is retried automatically: an uncertain outcome is surfaced, and the user decides;
/// - while an outcome is uncertain, a different command is refused until the user resends or discards the pending one.
class VehicleCommandController extends GetxController {
  VehicleCommandController({
    CommandRepository? repository,
    String Function()? generateKey,
  }) : _injected = repository,
       _generateKey = generateKey ?? generateUuidV4;

  final CommandRepository? _injected;
  final String Function() _generateKey;
  CommandRepository get _repository =>
      _injected ?? Get.find<CommandRepository>();

  final catalogueStatus = ViewStatus.idle.obs;
  final catalogue = <CommandType>[].obs;

  final submission = CommandSubmissionStatus.idle.obs;
  final lastCommand = Rxn<VehicleCommand>();
  final failure = Rxn<AppFailure>();

  /// True while any command operation is in flight.
  final busy = false.obs;

  final vehicleCommands = <VehicleCommand>[].obs;
  final pendingApprovals = <VehicleCommand>[].obs;
  final pendingApprovalsStatus = ViewStatus.idle.obs;
  final audit = <CommandAuditEntry>[].obs;

  _PendingSubmission? _pending;

  /// The idempotency key of the submission waiting for the user's decision, if any.
  String? get pendingKey => _pending?.key;

  Future<void> loadCatalogue() async {
    catalogueStatus.value = ViewStatus.loading;
    try {
      final types = await _repository.listCommandTypes();
      catalogue.assignAll(types);
      catalogueStatus.value = types.isEmpty
          ? ViewStatus.empty
          : ViewStatus.success;
    } on AppFailure catch (error) {
      failure.value = error;
      catalogueStatus.value = ViewStatus.error;
    }
  }

  /// Submits [request] to [vehicleId]. Returns true when the server accepted it.
  /// [requireReason] is false for a command the server accepts without a reason (a location request, S06 rule 1).
  Future<bool> requestCommand({
    required String vehicleId,
    required CommandRequest request,
    bool requireReason = true,
  }) async {
    if (busy.value) {
      return false;
    }
    if (submission.value == CommandSubmissionStatus.uncertain &&
        _pending != null) {
      failure.value = const AppFailure(
        kind: FailureKind.conflict,
        message: 'The previous command has no known outcome. Resend it or discard it first.',
      );
      return false;
    }
    if (requireReason && request.reason.trim().isEmpty) {
      failure.value = const AppFailure(
        kind: FailureKind.validation,
        message: 'Give a reason for this command.',
        fields: {'reason': 'required'},
      );
      return false;
    }
    _pending = _PendingSubmission(
      vehicleId: vehicleId,
      request: request,
      key: _generateKey(),
    );
    return _send();
  }

  /// Sends the pending submission again with its original key. Only call this when the user asks for it.
  Future<bool> resendPending() {
    if (_pending == null) {
      return Future.value(false);
    }
    return _send();
  }

  /// Gives up on the pending submission. Check the vehicle's commands first: it may have been created.
  void discardPending() {
    _pending = null;
    submission.value = CommandSubmissionStatus.idle;
    failure.value = null;
  }

  Future<bool> _send() async {
    final pending = _pending;
    if (pending == null || busy.value) {
      return false;
    }
    busy.value = true;
    submission.value = CommandSubmissionStatus.submitting;
    failure.value = null;
    try {
      final command = await _repository.submitCommand(
        pending.vehicleId,
        idempotencyKey: pending.key,
        request: pending.request,
      );
      lastCommand.value = command;
      _pending = null;
      submission.value = CommandSubmissionStatus.sent;
      return true;
    } on AppFailure catch (error) {
      failure.value = error;
      if (error.uncertain) {
        submission.value = CommandSubmissionStatus.uncertain;
      } else {
        // The server refused it: nothing was created, so a later attempt may use a new key.
        _pending = null;
        submission.value = CommandSubmissionStatus.failed;
      }
      return false;
    } finally {
      busy.value = false;
    }
  }

  Future<void> loadVehicleCommands(String vehicleId) async {
    try {
      final page = await _repository.listVehicleCommands(vehicleId);
      vehicleCommands.assignAll(page.items);
    } on AppFailure catch (error) {
      failure.value = error;
    }
  }

  Future<void> loadPendingApprovals() async {
    pendingApprovalsStatus.value = ViewStatus.loading;
    try {
      final page = await _repository.listCommands(status: 'PENDING_APPROVAL');
      pendingApprovals.assignAll(page.items);
      pendingApprovalsStatus.value = pendingApprovals.isEmpty
          ? ViewStatus.empty
          : ViewStatus.success;
    } on AppFailure catch (error) {
      failure.value = error;
      pendingApprovalsStatus.value = ViewStatus.error;
    }
  }

  Future<void> loadAudit(String commandId) async {
    try {
      audit.assignAll(await _repository.getAudit(commandId));
    } on AppFailure catch (error) {
      failure.value = error;
    }
  }

  /// Approve a pending command (a supervisor, not the requester: the server refuses self-approval).
  Future<bool> approve(String commandId, {String? comment}) {
    return _decide(
      () => _repository.approveCommand(commandId, comment: comment),
    );
  }

  Future<bool> reject(String commandId, {required String reason}) {
    return _decide(() => _repository.rejectCommand(commandId, reason: reason));
  }

  Future<bool> cancel(String commandId, {required String reason}) {
    return _decide(() => _repository.cancelCommand(commandId, reason: reason));
  }

  Future<bool> _decide(Future<VehicleCommand> Function() action) async {
    if (busy.value) {
      return false;
    }
    busy.value = true;
    failure.value = null;
    try {
      final updated = await action();
      lastCommand.value = updated;
      _replaceIn(vehicleCommands, updated);
      _replaceIn(pendingApprovals, updated);
      pendingApprovals.removeWhere(
        (c) => c.status != CommandStatus.pendingApproval,
      );
      return true;
    } on AppFailure catch (error) {
      failure.value = error;
      return false;
    } finally {
      busy.value = false;
    }
  }

  static void _replaceIn(RxList<VehicleCommand> list, VehicleCommand updated) {
    final index = list.indexWhere((item) => item.id == updated.id);
    if (index >= 0) {
      list[index] = updated;
    }
  }
}
