import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../../core/cache/cache_store.dart';
import '../../../../core/connectivity/connectivity_service.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/security/permissions.dart';
import '../../../../core/state/view_status.dart';
import '../../../auth/domain/entities/reauth.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/vehicle_command.dart';
import '../../domain/repositories/command_repository.dart';
import '../controllers/vehicle_command_controller.dart';

/// Commands a technician runs from the web (S06 rule 3, M20 rule 5): not offered on the phone.
bool isTechnicianCommand(String code) {
  final value = code.toUpperCase();
  return const [
    'REBOOT',
    'RESTART',
    'RESET',
    'INTERVAL',
    'CONFIG',
    'FIRMWARE',
    'APN',
    'PARAM',
  ].any(value.contains);
}

/// The password is asked again for a sensitive type, a type the catalogue marks, and a door lock (S06 rule 2).
bool needsReauth(CommandType type) =>
    type.requiresReauthentication == true ||
    type.isSensitive ||
    type.code.toUpperCase().contains('LOCK');

/// A command that goes through the reason step: it asks for the password, waits for approval or is safety critical.
bool needsReason(CommandType type) =>
    needsReauth(type) ||
    type.requiresApproval == true ||
    type.safetyCritical == true;

/// The catalogue as the phone offers it: switched-on types, no technician commands, and sensitive types only for a
/// user who may request them (`COMMAND_SENSITIVE_CREATE`; no company role has it). The server still checks each one.
List<CommandType> commandOptions(
  Iterable<CommandType> catalogue, {
  required bool sensitiveAllowed,
}) => [
  for (final type in catalogue)
    if (type.enabled != false &&
        !isTechnicianCommand(type.code) &&
        (sensitiveAllowed || !type.isSensitive))
      type,
];

/// The command that undoes [code], so the two are never open together (M20 rule 1).
String? oppositeOf(String code) => switch (code.toUpperCase()) {
  'ENGINE_STOP' => 'ENGINE_RESUME',
  'ENGINE_RESUME' => 'ENGINE_STOP',
  'ENGINE_START' => 'ENGINE_STOP',
  'DOOR_LOCK' || 'LOCK_DOORS' => 'DOOR_UNLOCK',
  'DOOR_UNLOCK' || 'UNLOCK_DOORS' => 'DOOR_LOCK',
  _ => null,
};

/// M20: one vehicle's command requests, the open one on top, then the earlier ones, 20 at a time. The open request is
/// read again every [pollInterval] (no command events on the socket; contract §8.3 says poll 2-5 s).
class VehicleCommandsController extends GetxController {
  VehicleCommandsController({
    CommandRepository? repository,
    AuthController? auth,
    CacheStore? cache,
    ConnectivityService? connectivity,
    DateTime Function()? clock,
    this.pollInterval = const Duration(seconds: 5),
    this.initialVehicleId,
  }) : _injectedRepository = repository,
       _injectedAuth = auth,
       _injectedCache = cache,
       _injectedConnectivity = connectivity,
       _clock = clock ?? DateTime.now;

  static const pageSize = 20;

  final Duration pollInterval;
  final String? initialVehicleId;
  final CommandRepository? _injectedRepository;
  final AuthController? _injectedAuth;
  final CacheStore? _injectedCache;
  final ConnectivityService? _injectedConnectivity;
  final DateTime Function() _clock;

  CommandRepository get _repository =>
      _injectedRepository ?? Get.find<CommandRepository>();
  AuthController get _auth => _injectedAuth ?? Get.find<AuthController>();
  CacheStore get _cache => _injectedCache ?? Get.find<CacheStore>();
  ConnectivityService get _connectivity =>
      _injectedConnectivity ?? Get.find<ConnectivityService>();

  late String? _vehicleId = initialVehicleId;
  String? get vehicleId => _vehicleId;

  final items = <VehicleCommand>[].obs;
  final catalogue = <CommandType>[].obs;
  final status = ViewStatus.idle.obs;
  final failure = Rxn<AppFailure>();
  final offline = false.obs;
  final lastSync = Rxn<DateTime>();
  final hasMore = false.obs;
  int _page = 0;
  Timer? _poll;

  /// The user may ask for a command at all (`COMMAND_CREATE`). The server still decides each one.
  bool get canRequest => _auth.access.can(Permissions.commandCreate);

  bool get canRequestSensitive =>
      _auth.access.can(Permissions.commandSensitiveCreate);

  /// The open request (M20 shows one), newest first.
  VehicleCommand? get current =>
      items.where((c) => !c.status.isFinal).firstOrNull;

  List<VehicleCommand> get previous {
    final open = current;
    return [
      for (final command in items)
        if (!identical(command, open)) command,
    ];
  }

  String nameOf(String code) =>
      catalogue.where((t) => t.code == code).firstOrNull?.name ?? code;

  CommandType? typeOf(String code) =>
      catalogue.where((t) => t.code == code).firstOrNull;

  @override
  void onInit() {
    super.onInit();
    final argument = Get.arguments;
    if (_vehicleId == null && argument is String) {
      _vehicleId = argument;
    }
    offline.value = !_connectivity.online.value;
    _restoreCache();
    unawaited(load());
    _poll = Timer.periodic(pollInterval, (_) {
      if (current != null && !offline.value) {
        unawaited(_refreshCurrent());
      }
    });
  }

  @override
  void onClose() {
    _poll?.cancel();
    super.onClose();
  }

  Future<void> load() async {
    final id = _vehicleId;
    if (id == null) {
      return;
    }
    status.value = items.isEmpty ? ViewStatus.loading : ViewStatus.refreshing;
    try {
      if (catalogue.isEmpty) {
        try {
          catalogue.assignAll(await _repository.listCommandTypes());
        } on AppFailure {
          // Names fall back to the codes.
        }
      }
      final page = await _repository.listVehicleCommands(id, size: pageSize);
      items.assignAll(_newestFirst(page.items));
      hasMore.value = page.hasNext;
      _page = 0;
      offline.value = false;
      failure.value = null;
      lastSync.value = _clock().toUtc();
      status.value = items.isEmpty ? ViewStatus.empty : ViewStatus.success;
      await _saveCache();
    } on AppFailure catch (error) {
      failure.value = error;
      offline.value =
          error.kind == FailureKind.network ||
          error.kind == FailureKind.timeout;
      status.value = items.isEmpty ? ViewStatus.error : ViewStatus.success;
    }
  }

  Future<void> loadMore() async {
    final id = _vehicleId;
    if (id == null || !hasMore.value || offline.value) {
      return;
    }
    try {
      final page = await _repository.listVehicleCommands(
        id,
        page: _page + 1,
        size: pageSize,
      );
      final known = {for (final c in items) c.id};
      items.addAll(page.items.where((c) => !known.contains(c.id)));
      hasMore.value = page.hasNext;
      _page++;
    } on AppFailure catch (error) {
      failure.value = error;
    }
  }

  Future<void> _refreshCurrent() async {
    final open = current;
    if (open == null) {
      return;
    }
    try {
      final fresh = await _repository.getCommand(open.id);
      final index = items.indexWhere((c) => c.id == fresh.id);
      if (index >= 0) {
        items[index] = fresh;
      }
    } on AppFailure {
      // The next poll tries again.
    }
  }

  static List<VehicleCommand> _newestFirst(List<VehicleCommand> list) =>
      [...list]..sort(
        (a, b) =>
            (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)),
      );

  String? get _cacheKey {
    final user = _auth.current?.user;
    final id = _vehicleId;
    return user == null || id == null
        ? null
        : 'commands:${user.id}:${user.companyId ?? '-'}:$id';
  }

  void _restoreCache() {
    final key = _cacheKey;
    final entry = key == null ? null : _cache.read(key);
    if (entry == null) {
      return;
    }
    try {
      items.assignAll([
        for (final json in entry.data['items'] as List)
          _fromJson(json as Map<String, dynamic>),
      ]);
      lastSync.value = entry.savedAt;
      status.value = items.isEmpty ? ViewStatus.empty : ViewStatus.success;
    } on Object {
      // An older cache: load fresh data instead.
    }
  }

  Future<void> _saveCache() async {
    final key = _cacheKey;
    if (key == null) {
      return;
    }
    await _cache.write(key, {
      'items': [
        for (final c in items)
          {
            'id': c.id,
            'vehicleId': c.vehicleId,
            'commandType': c.commandType,
            'status': c.statusRaw,
            'createdAt': c.createdAt?.toIso8601String(),
            'finishedAt': c.finishedAt?.toIso8601String(),
          },
      ],
    }, _clock().toUtc());
  }

  static VehicleCommand _fromJson(Map<String, dynamic> json) {
    DateTime? date(String key) =>
        json[key] is String ? DateTime.tryParse(json[key] as String) : null;
    return VehicleCommand(
      id: json['id'] as String,
      vehicleId: json['vehicleId'] as String? ?? '',
      commandType: json['commandType'] as String? ?? '',
      status: CommandStatus.fromRaw(json['status'] as String?),
      statusRaw: json['status'] as String?,
      createdAt: date('createdAt'),
      finishedAt: date('finishedAt'),
    );
  }
}

enum CommandIssue {
  wrongPassword,
  locked,
  checkFailed,
  offline,
  notAllowed,
  notSupported,

  /// 401 `REAUTHENTICATION_REQUIRED`: the command service wants a recent sign-in.
  recentSignIn,

  /// The outcome is unknown; the user resends the same request (same key) or discards it.
  uncertain,

  /// The server refused it with its own reason (safety check, duplicate…), shown as sent.
  refused,
  generic,
}

/// S06: choose the command → reason and warnings → password, then one request with one `Idempotency-Key`. A command
/// that needs neither a reason nor a password (a location request) is sent from the first step (S06 rule 1). Nothing
/// is queued offline or resent on its own (M20 rule 2).
class CommandRequestController extends GetxController {
  CommandRequestController({
    required this.vehicleId,
    required this.plate,
    required this.options,
    this.openRequests = const [],
    CommandRepository? repository,
    Reauthenticator? reauthenticator,
    ConnectivityService? connectivity,
    VehicleCommandController? submitter,
  }) : _injectedReauth = reauthenticator,
       _injectedConnectivity = connectivity,
       submitter =
           submitter ?? VehicleCommandController(repository: repository);

  static const maxAttempts = 5;
  static const minReason = 10;
  static const maxReason = 500;

  final String vehicleId;
  final String plate;

  /// The commands offered (already filtered for this user and the phone).
  final List<CommandType> options;
  final List<VehicleCommand> openRequests;
  final VehicleCommandController submitter;
  final Reauthenticator? _injectedReauth;
  final ConnectivityService? _injectedConnectivity;

  Reauthenticator get _reauth => _injectedReauth ?? Get.find<Reauthenticator>();
  ConnectivityService get _connectivity =>
      _injectedConnectivity ?? Get.find<ConnectivityService>();

  final step = 1.obs;
  final selected = Rxn<CommandType>();
  final reason = TextEditingController();
  final reasonInvalid = false.obs;
  final password = TextEditingController();
  final issue = Rxn<CommandIssue>();
  final serverMessage = RxnString();
  final attemptsLeft = maxAttempts.obs;
  final sent = Rxn<VehicleCommand>();
  final checking = false.obs;

  RxBool get busy => submitter.busy;

  bool get _busy => busy.value || checking.value;

  @override
  void onClose() {
    reason.dispose();
    password.dispose();
    submitter.onClose();
    super.onClose();
  }

  /// The open request that blocks [type] (the same command, or its opposite).
  VehicleCommand? openFor(CommandType type) {
    final code = type.code.toUpperCase();
    final opposite = oppositeOf(code);
    return openRequests.where((c) {
      final other = c.commandType.toUpperCase();
      return !c.status.isFinal && (other == code || other == opposite);
    }).firstOrNull;
  }

  bool get _needsReason {
    final type = selected.value;
    return type != null && needsReason(type);
  }

  /// 1 (sent from the list), 2 (with a reason) or 3 (with the password).
  int get totalSteps {
    final type = selected.value;
    if (type == null) {
      return 3;
    }
    return needsReauth(type)
        ? 3
        : needsReason(type)
        ? 2
        : 1;
  }

  /// The next press sends the request (the last step of this command).
  bool get sendsNext => step.value >= totalSteps;

  void choose(CommandType type) {
    if (_busy || step.value != 1) {
      return;
    }
    selected.value = type;
    issue.value = null;
  }

  Future<void> next() async {
    final type = selected.value;
    if (type == null || openFor(type) != null || _busy) {
      return;
    }
    if (step.value == 2) {
      final length = reason.text.trim().length;
      reasonInvalid.value =
          _needsReason && (length < minReason || length > maxReason);
      if (reasonInvalid.value) {
        return;
      }
    }
    if (sendsNext) {
      await _submit();
      return;
    }
    step.value++;
  }

  bool back() {
    if (step.value > 1 && !_busy) {
      step.value--;
      issue.value = null;
      return true;
    }
    return false;
  }

  /// Step 3: the password, then the request.
  Future<void> send() => _submit();

  /// After an uncertain answer: the same request again, with the same key (the server returns the existing one).
  Future<void> resend() async {
    if (_busy) {
      return;
    }
    issue.value = null;
    if (!await _connectivity.refreshNow()) {
      issue.value = CommandIssue.offline;
      return;
    }
    if (await submitter.resendPending()) {
      sent.value = submitter.lastCommand.value;
    } else {
      _onFailure(submitter.failure.value);
    }
  }

  void discard() {
    submitter.discardPending();
    issue.value = null;
  }

  Future<void> _submit() async {
    final type = selected.value;
    if (type == null || _busy || issue.value == CommandIssue.locked) {
      return;
    }
    issue.value = null;
    serverMessage.value = null;
    if (!await _connectivity.refreshNow()) {
      issue.value = CommandIssue.offline;
      return;
    }
    String? token;
    if (needsReauth(type)) {
      if (password.text.isEmpty) {
        issue.value = CommandIssue.wrongPassword;
        return;
      }
      checking.value = true;
      try {
        final checked = await _reauth.reauthenticate(
          password: password.text,
          operation: 'command:${type.code}:$vehicleId',
        );
        token = checked.value;
        password.clear();
      } on AppFailure catch (error) {
        if (error.kind == FailureKind.unauthorized ||
            error.kind == FailureKind.locked) {
          attemptsLeft.value = attemptsLeft.value - 1;
          issue.value =
              attemptsLeft.value <= 0 || error.kind == FailureKind.locked
              ? CommandIssue.locked
              : CommandIssue.wrongPassword;
        } else {
          issue.value = switch (error.kind) {
            FailureKind.network || FailureKind.timeout => CommandIssue.offline,
            _ => CommandIssue.checkFailed,
          };
        }
        return;
      } finally {
        checking.value = false;
      }
    }
    final ok = await submitter.requestCommand(
      vehicleId: vehicleId,
      request: CommandRequest(
        commandType: type.code,
        reason: reason.text.trim(),
        reauthToken: token,
      ),
      requireReason: _needsReason,
    );
    if (ok) {
      sent.value = submitter.lastCommand.value;
      return;
    }
    _onFailure(submitter.failure.value);
  }

  void _onFailure(AppFailure? error) {
    if (submitter.submission.value == CommandSubmissionStatus.uncertain) {
      issue.value = CommandIssue.uncertain;
      return;
    }
    if (error == null) {
      issue.value = CommandIssue.generic;
      return;
    }
    final code = error.code?.toUpperCase();
    issue.value = switch (error.kind) {
      FailureKind.reauthenticationRequired => CommandIssue.recentSignIn,
      FailureKind.network || FailureKind.timeout => CommandIssue.offline,
      FailureKind.forbidden => CommandIssue.notAllowed,
      _
          when code == 'COMMAND_NOT_SUPPORTED' ||
              code == 'COMMAND_TYPE_DISABLED' ||
              code == 'FLEET-016' =>
        CommandIssue.notSupported,
      FailureKind.conflict || FailureKind.validation => CommandIssue.refused,
      _ => CommandIssue.generic,
    };
    if (issue.value == CommandIssue.refused) {
      serverMessage.value = error.message;
    }
  }
}
