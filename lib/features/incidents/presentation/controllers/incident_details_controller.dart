import 'dart:async';

import 'package:get/get.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/state/view_status.dart';
import '../../domain/entities/incident.dart';
import '../../domain/repositories/incident_repository.dart';
import 'incident_queue_controller.dart';

/// One incident and its lifecycle: claim, verify, actions, approvals, escalation, resolution, review, closure.
///
/// Every mutation:
/// - is refused while another mutation is in flight (double-tap guard);
/// - is never retried by the app: a failed or timed-out call leaves the outcome to the user;
/// - reloads the incident afterwards, so the screen shows the server's state, not a guess.
///
/// Server permissions decide every action. [allowedActions] only hides what the backend would refuse anyway.
class IncidentDetailsController extends GetxController {
  IncidentDetailsController({IncidentRepository? repository})
    : _injected = repository;

  final IncidentRepository? _injected;
  IncidentRepository get _repository =>
      _injected ?? Get.find<IncidentRepository>();

  final status = ViewStatus.idle.obs;
  final incident = Rxn<Incident>();
  final failure = Rxn<AppFailure>();

  /// True while a mutation is in flight.
  final busy = false.obs;

  /// The outcome of the last action execution. When [ActionExecutionResult.approvalRequired] is set, the request
  /// waits for a supervisor.
  final lastActionResult = Rxn<ActionExecutionResult>();

  /// The Google Maps link of the last shared location.
  final sharedLocationUrl = RxnString();

  String? _incidentId;

  String? get incidentId => _incidentId;

  /// Whether the backend currently allows [actionCode] on this incident. Unknown until the incident is loaded.
  bool allowsAction(String actionCode) =>
      incident.value?.allowedActions.contains(actionCode) ?? false;

  Future<void> loadIncident(String id) async {
    _incidentId = id;
    status.value = ViewStatus.loading;
    failure.value = null;
    try {
      incident.value = await _repository.getIncident(id);
      status.value = ViewStatus.success;
    } on AppFailure catch (error) {
      failure.value = error;
      status.value = ViewStatus.error;
    }
  }

  Future<bool> claim() =>
      _mutate(() => _repository.claimIncident(_requireId()));

  Future<bool> verify({String? notes}) =>
      _mutate(() => _repository.verifyIncident(_requireId(), notes: notes));

  Future<bool> executeAction(
    String actionCode, {
    String? description,
    Map<String, Object?>? metadata,
  }) async {
    if (busy.value) {
      return false;
    }
    final id = _requireId();
    return _run(() async {
      final result = await _repository.executeAction(
        id,
        actionCode: actionCode,
        description: description,
        metadata: metadata,
      );
      lastActionResult.value = result;
      return result.incident;
    });
  }

  Future<bool> approveRequest(String requestId, {String? comment}) {
    return _mutate(
      () => _repository.approveActionRequest(
        _requireId(),
        requestId,
        comment: comment,
      ),
    );
  }

  Future<bool> rejectRequest(String requestId, {required String reason}) {
    if (reason.trim().isEmpty) {
      return _reject('Give a reason for rejecting the request.');
    }
    return _mutate(
      () => _repository.rejectActionRequest(
        _requireId(),
        requestId,
        reason: reason,
      ),
    );
  }

  Future<bool> escalate({
    required String target,
    String? toUserId,
    required String reason,
  }) {
    if (reason.trim().isEmpty) {
      return _reject('Give a reason for the escalation.');
    }
    return _mutate(
      () => _repository.escalateIncident(
        _requireId(),
        target: target,
        toUserId: toUserId,
        reason: reason,
      ),
    );
  }

  Future<bool> assign({required String assigneeId, required String reason}) {
    return _mutate(
      () => _repository.assignIncident(
        _requireId(),
        assigneeId: assigneeId,
        reason: reason,
      ),
    );
  }

  Future<bool> resolve(String resolution) {
    if (resolution.trim().isEmpty) {
      return _reject('Describe how the incident was resolved.');
    }
    return _mutate(
      () => _repository.resolveIncident(_requireId(), resolution: resolution),
    );
  }

  /// A supervisor's decision: `APPROVED` closes the review, `REJECTED` sends the incident back.
  Future<bool> review({required String decision, String? comment}) {
    return _mutate(
      () => _repository.reviewIncident(
        _requireId(),
        decision: decision,
        comment: comment,
      ),
    );
  }

  Future<bool> close({String? comment}) =>
      _mutate(() => _repository.closeIncident(_requireId(), comment: comment));

  Future<bool> reopen(String reason) {
    if (reason.trim().isEmpty) {
      return _reject('Give a reason for reopening the incident.');
    }
    return _mutate(
      () => _repository.reopenIncident(_requireId(), reason: reason),
    );
  }

  Future<bool> markFalsePositive(String reason) {
    if (reason.trim().isEmpty) {
      return _reject('Give a reason for marking a false positive.');
    }
    return _mutate(
      () => _repository.markFalsePositive(_requireId(), reason: reason),
    );
  }

  Future<bool> addNote(String note) {
    if (note.trim().isEmpty) {
      return _reject('The note is empty.');
    }
    return _mutate(() => _repository.addNote(_requireId(), note: note.trim()));
  }

  Future<bool> shareLocation({
    required double latitude,
    required double longitude,
    required String channel,
    required String recipient,
  }) async {
    if (busy.value) {
      return false;
    }
    final id = _requireId();
    busy.value = true;
    failure.value = null;
    try {
      final shared = await _repository.shareLocation(
        id,
        latitude: latitude,
        longitude: longitude,
        channel: channel,
        recipient: recipient,
      );
      sharedLocationUrl.value = shared.url;
      await _reloadAfterChange(id);
      return true;
    } on AppFailure catch (error) {
      failure.value = error;
      return false;
    } finally {
      busy.value = false;
    }
  }

  String _requireId() {
    final id = _incidentId;
    if (id == null) {
      throw StateError('loadIncident must be called before an incident action');
    }
    return id;
  }

  Future<bool> _mutate(Future<Incident> Function() action) {
    return _run(action);
  }

  Future<bool> _run(Future<Incident> Function() action) async {
    if (busy.value) {
      return false;
    }
    busy.value = true;
    failure.value = null;
    try {
      incident.value = await action();
      _refreshQueue();
      return true;
    } on AppFailure catch (error) {
      failure.value = error;
      // A conflict means the state changed under the screen: show what the server says now.
      if (error.kind == FailureKind.conflict && _incidentId != null) {
        unawaited(_reloadAfterChange(_incidentId!));
      }
      return false;
    } finally {
      busy.value = false;
    }
  }

  Future<void> _reloadAfterChange(String id) async {
    try {
      incident.value = await _repository.getIncident(id);
    } on AppFailure catch (error) {
      failure.value = error;
    }
  }

  void _refreshQueue() {
    if (Get.isRegistered<IncidentQueueController>()) {
      unawaited(Get.find<IncidentQueueController>().reload());
    }
  }

  Future<bool> _reject(String message) {
    failure.value = AppFailure(kind: FailureKind.validation, message: message);
    return Future.value(false);
  }
}
