import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../core/connectivity/connectivity_service.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/state/view_status.dart';
import '../../incidents/domain/entities/incident.dart';
import '../../incidents/domain/repositories/incident_repository.dart';
import '../domain/theft.dart';

/// M19: a vehicle in theft mode. The position comes from the fleet's live feed; the mode itself is read again every
/// [pollInterval], so the screen notices when someone ends it (M19 `ended`).
class TheftActiveController extends GetxController {
  TheftActiveController({
    TheftRepository? repository,
    IncidentRepository? incidents,
    this.pollInterval = const Duration(seconds: 15),
    String? initialVehicleId,
  }) : _injectedRepository = repository,
       _injectedIncidents = incidents,
       _vehicleId = initialVehicleId;

  final Duration pollInterval;
  final TheftRepository? _injectedRepository;
  final IncidentRepository? _injectedIncidents;
  String? _vehicleId;

  TheftRepository get _repository =>
      _injectedRepository ?? Get.find<TheftRepository>();

  final theft = Rxn<TheftState>();
  final incident = Rxn<Incident>();
  final status = ViewStatus.idle.obs;
  final failure = Rxn<AppFailure>();

  /// The mode was on and is now off (cancelled, or recovered by monitoring) while the screen was open.
  final ended = false.obs;
  Timer? _poll;

  String? get vehicleId => _vehicleId;

  @override
  void onInit() {
    super.onInit();
    final argument = Get.arguments;
    if (_vehicleId == null && argument is String) {
      _vehicleId = argument;
    }
    unawaited(load());
    _poll = Timer.periodic(pollInterval, (_) => unawaited(load()));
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
    if (theft.value == null) {
      status.value = ViewStatus.loading;
    }
    try {
      final next = await _repository.state(id);
      final wasActive = theft.value?.isActive ?? false;
      theft.value = next;
      failure.value = null;
      status.value = ViewStatus.success;
      if (wasActive && !next.isActive) {
        ended.value = true;
        _poll?.cancel();
      }
      final incidentId = next.active?.incidentId;
      if (incidentId != null && incident.value?.id != incidentId) {
        unawaited(_loadIncident(incidentId));
      }
    } on AppFailure catch (error) {
      failure.value = error;
      if (theft.value == null) {
        status.value = ViewStatus.error;
      }
    }
  }

  Future<void> _loadIncident(String id) async {
    try {
      final repository =
          _injectedIncidents ??
          (Get.isRegistered<IncidentRepository>()
              ? Get.find<IncidentRepository>()
              : null);
      incident.value = await repository?.getIncident(id);
    } on AppFailure {
      // The incident link still works without its state.
    }
  }
}

enum TheftIssue {
  /// 401 from `/auth/reauth`.
  wrongPassword,

  /// Three wrong passwords: the sheet stops and suggests calling monitoring (S04 rule 5).
  locked,

  /// The check failed for another reason (400, a malformed answer).
  checkFailed,
  offline,
  notAllowed,

  /// A timeout after the request left: the outcome is unknown, so the state is read before any new attempt.
  uncertain,
  generic,
}

/// S04: report a theft in three steps (reason → incident → password). The password is checked with
/// `POST /auth/reauth` for this vehicle, and the one-time token goes with `POST …/theft`. Nothing is resent on its
/// own (no auto-retry); after an uncertain answer the vehicle's state is read first (S04 rule 2).
class TheftActivateController extends GetxController {
  TheftActivateController({
    required this.vehicleId,
    required this.plate,
    required this.state,
    TheftRepository? repository,
    ConnectivityService? connectivity,
  }) : _injectedRepository = repository,
       _injectedConnectivity = connectivity;

  static const maxAttempts = 3;
  static const minOtherDetails = 10;

  final String vehicleId;
  final String plate;
  final TheftState state;
  final TheftRepository? _injectedRepository;
  final ConnectivityService? _injectedConnectivity;

  TheftRepository get _repository =>
      _injectedRepository ?? Get.find<TheftRepository>();
  ConnectivityService get _connectivity =>
      _injectedConnectivity ?? Get.find<ConnectivityService>();

  final step = 1.obs;
  final reason = TheftReason.notInPlace.obs;
  final details = TextEditingController();
  final detailsInvalid = false.obs;

  /// Null: a new theft incident. Otherwise the open incident to link.
  final linkIncidentId = RxnString();
  final password = TextEditingController();
  final busy = false.obs;
  final issue = Rxn<TheftIssue>();
  final attemptsLeft = maxAttempts.obs;

  /// Set when theft mode is on (just activated, or found already on).
  final activated = false.obs;
  bool _uncertain = false;

  List<TheftIncidentRef> get linkable => state.openIncidents;

  @override
  void onClose() {
    details.dispose();
    password.dispose();
    super.onClose();
  }

  void next() {
    if (step.value == 1) {
      final text = details.text.trim();
      detailsInvalid.value =
          reason.value == TheftReason.other && text.length < minOtherDetails;
      if (detailsInvalid.value || text.length > 500) {
        return;
      }
    }
    if (step.value < 3) {
      step.value++;
    }
  }

  /// One step back; false on the first step (the sheet closes).
  bool back() {
    if (step.value > 1) {
      step.value--;
      issue.value = null;
      return true;
    }
    return false;
  }

  Future<void> activate() async {
    if (busy.value || issue.value == TheftIssue.locked) {
      return;
    }
    if (password.text.isEmpty) {
      issue.value = TheftIssue.wrongPassword;
      return;
    }
    issue.value = null;
    if (!await _connectivity.refreshNow()) {
      issue.value = TheftIssue.offline;
      return;
    }
    busy.value = true;
    try {
      if (_uncertain) {
        // The last attempt may have gone through: never send it twice.
        final current = await _repository.state(vehicleId);
        _uncertain = false;
        if (current.isActive) {
          activated.value = true;
          return;
        }
      }
      final ReauthToken token;
      try {
        token = await _repository.reauthenticate(
          password: password.text,
          operation: 'theft.activate:$vehicleId',
        );
      } on AppFailure catch (error) {
        _onReauthFailure(error);
        return;
      }
      password.clear();
      await _repository.activate(
        vehicleId,
        reason: reason.value,
        details: details.text,
        linkIncidentId: linkIncidentId.value,
        reauth: token,
      );
      activated.value = true;
    } on AppFailure catch (error) {
      if (error.uncertain ||
          error.kind == FailureKind.timeout ||
          error.kind == FailureKind.network) {
        _uncertain = error.uncertain || error.kind == FailureKind.timeout;
        issue.value = _uncertain ? TheftIssue.uncertain : TheftIssue.offline;
      } else if (error.kind == FailureKind.forbidden) {
        issue.value = TheftIssue.notAllowed;
      } else if (error.kind == FailureKind.conflict) {
        // Already on (another user, or the earlier attempt): show it.
        activated.value = true;
      } else {
        issue.value = TheftIssue.generic;
      }
    } finally {
      busy.value = false;
    }
  }

  void _onReauthFailure(AppFailure error) {
    if (error.kind == FailureKind.unauthorized ||
        error.kind == FailureKind.locked) {
      attemptsLeft.value = attemptsLeft.value - 1;
      issue.value = attemptsLeft.value <= 0 || error.kind == FailureKind.locked
          ? TheftIssue.locked
          : TheftIssue.wrongPassword;
      return;
    }
    issue.value = switch (error.kind) {
      FailureKind.network || FailureKind.timeout => TheftIssue.offline,
      FailureKind.forbidden => TheftIssue.notAllowed,
      _ => TheftIssue.checkFailed,
    };
  }
}

/// S05: end theft mode with a reason and the password. The incident stays open at the monitoring centre.
class TheftCancelController extends GetxController {
  TheftCancelController({
    required this.vehicleId,
    TheftRepository? repository,
    ConnectivityService? connectivity,
  }) : _injectedRepository = repository,
       _injectedConnectivity = connectivity;

  final String vehicleId;
  final TheftRepository? _injectedRepository;
  final ConnectivityService? _injectedConnectivity;

  TheftRepository get _repository =>
      _injectedRepository ?? Get.find<TheftRepository>();
  ConnectivityService get _connectivity =>
      _injectedConnectivity ?? Get.find<ConnectivityService>();

  final reason = TheftEndReason.recovered.obs;
  final password = TextEditingController();
  final busy = false.obs;
  final issue = Rxn<TheftIssue>();
  final passwordMissing = false.obs;
  final attemptsLeft = TheftActivateController.maxAttempts.obs;
  final done = false.obs;

  @override
  void onClose() {
    password.dispose();
    super.onClose();
  }

  Future<void> submit() async {
    if (busy.value || issue.value == TheftIssue.locked) {
      return;
    }
    passwordMissing.value = password.text.isEmpty;
    if (passwordMissing.value) {
      return;
    }
    issue.value = null;
    if (!await _connectivity.refreshNow()) {
      issue.value = TheftIssue.offline;
      return;
    }
    busy.value = true;
    try {
      await _repository.cancel(
        vehicleId,
        reason: reason.value,
        password: password.text,
      );
      password.clear();
      done.value = true;
    } on AppFailure catch (error) {
      if (error.kind == FailureKind.unauthorized) {
        attemptsLeft.value = attemptsLeft.value - 1;
        issue.value = attemptsLeft.value <= 0
            ? TheftIssue.locked
            : TheftIssue.wrongPassword;
      } else {
        issue.value = switch (error.kind) {
          FailureKind.network || FailureKind.timeout => TheftIssue.offline,
          FailureKind.forbidden => TheftIssue.notAllowed,
          // Already ended by monitoring: nothing left to cancel.
          FailureKind.conflict => null,
          _ => TheftIssue.generic,
        };
        if (error.kind == FailureKind.conflict) {
          done.value = true;
        }
      }
    } finally {
      busy.value = false;
    }
  }
}
