import 'dart:async';

import 'package:get/get.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/state/view_status.dart';
import '../../../incidents/domain/entities/incident.dart';
import '../../../incidents/domain/repositories/incident_repository.dart';
import '../../domain/entities/alert.dart';
import '../../domain/repositories/alert_repository.dart';
import 'alert_list_controller.dart';
import 'alerts_feed_controller.dart';

/// One alert and its actions. Each action is guarded against a double tap, and a successful action refreshes the
/// alert list when it is on screen.
class AlertDetailsController extends GetxController {
  AlertDetailsController({
    AlertRepository? repository,
    IncidentRepository? incidents,
  }) : _injected = repository,
       _injectedIncidents = incidents;

  final AlertRepository? _injected;
  final IncidentRepository? _injectedIncidents;
  AlertRepository get _repository => _injected ?? Get.find<AlertRepository>();

  /// The incident the alert is linked to (M15), when the user may read it.
  final incident = Rxn<Incident>();

  /// The alert does not exist for this user: another company's, or deleted by retention (404, M15 `not-found`).
  bool get notFound => failure.value?.kind == FailureKind.notFound;

  @override
  void onInit() {
    super.onInit();
    final id = Get.arguments;
    if (id is String && id.isNotEmpty) {
      unawaited(loadAlert(id));
    }
  }

  final status = ViewStatus.idle.obs;
  final alert = Rxn<AlertOccurrence>();
  final failure = Rxn<AppFailure>();

  /// True while an action (acknowledge, link, resolve) is in flight.
  final busy = false.obs;

  String? _alertId;

  Future<void> loadAlert(String id) async {
    _alertId = id;
    status.value = ViewStatus.loading;
    failure.value = null;
    try {
      final loaded = await _repository.getAlert(id);
      alert.value = loaded;
      status.value = ViewStatus.success;
      // Opening the alert marks it read for this user (M15).
      if (Get.isRegistered<AlertsFeedController>()) {
        unawaited(Get.find<AlertsFeedController>().markRead(id));
      }
      unawaited(_loadIncident(loaded.incidentId));
    } on AppFailure catch (error) {
      failure.value = error;
      status.value = ViewStatus.error;
    }
  }

  Future<void> _loadIncident(String? incidentId) async {
    if (incidentId == null) {
      incident.value = null;
      return;
    }
    try {
      final repository =
          _injectedIncidents ??
          (Get.isRegistered<IncidentRepository>()
              ? Get.find<IncidentRepository>()
              : null);
      incident.value = await repository?.getIncident(incidentId);
    } on AppFailure {
      // Without INCIDENT_READ the card shows the link without its details.
      incident.value = null;
    }
  }

  Future<bool> acknowledge() {
    return _act(() => _repository.acknowledgeAlert(_requireId()));
  }

  Future<bool> linkToIncident(String incidentId) {
    if (incidentId.trim().isEmpty) {
      return _reject('Choose an incident to link.');
    }
    return _act(
      () => _repository.linkAlertToIncident(_requireId(), incidentId.trim()),
    );
  }

  Future<bool> resolve(String resolution) {
    if (resolution.trim().isEmpty) {
      return _reject('Write how the alert was resolved.');
    }
    return _act(
      () => _repository.resolveAlert(_requireId(), resolution: resolution),
    );
  }

  String _requireId() {
    final id = _alertId;
    if (id == null) {
      throw StateError('loadAlert must be called before an alert action');
    }
    return id;
  }

  Future<bool> _act(Future<AlertOccurrence> Function() action) async {
    if (busy.value) {
      return false;
    }
    busy.value = true;
    failure.value = null;
    try {
      alert.value = await action();
      // The list has its own failure state; a failed list refresh does not undo the action that succeeded.
      if (Get.isRegistered<AlertListController>()) {
        unawaited(Get.find<AlertListController>().reload());
      }
      return true;
    } on AppFailure catch (error) {
      failure.value = error;
      return false;
    } finally {
      busy.value = false;
    }
  }

  Future<bool> _reject(String message) {
    failure.value = AppFailure(kind: FailureKind.validation, message: message);
    return Future.value(false);
  }
}
