import 'package:get/get.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/state/view_status.dart';
import '../../domain/entities/incident.dart';
import '../../domain/repositories/incident_repository.dart';

/// The theft-response workflow, built from what the backend supports:
///
/// 1. report an incident of type `THEFT` for the vehicle (`reportTheft`);
/// 2. optionally request `IMMOBILIZATION_REQUEST`. It is never executed directly: the backend turns it into a request
///    that a supervisor must approve (`requestImmobilization` only reports the outcome).
///
/// The backend has no «theft mode» on/off endpoint, so this controller does not invent one. Nothing here is retried
/// automatically: a request whose outcome is unknown is shown as such, and the user decides what to do next.
class TheftResponseController extends GetxController {
  TheftResponseController({IncidentRepository? repository})
    : _injected = repository;

  static const String theftIncidentType = 'THEFT';
  static const String immobilizationAction = 'IMMOBILIZATION_REQUEST';

  final IncidentRepository? _injected;
  IncidentRepository get _repository =>
      _injected ?? Get.find<IncidentRepository>();

  final status = ViewStatus.idle.obs;
  final activeIncident = Rxn<Incident>();

  /// The approval request created by [requestImmobilization]. Null until one exists.
  final pendingRequest = Rxn<ActionRequest>();
  final failure = Rxn<AppFailure>();
  final busy = false.obs;

  /// Theft incidents of the vehicle, newest first.
  final theftIncidents = <Incident>[].obs;

  /// True when [requestImmobilization] returned an outcome the caller must not repeat (the request may exist).
  bool get outcomeUncertain => failure.value?.uncertain ?? false;

  Future<bool> reportTheft({
    required String vehicleId,
    required String description,
    double? latitude,
    double? longitude,
  }) async {
    if (busy.value) {
      return false;
    }
    if (vehicleId.trim().isEmpty || description.trim().isEmpty) {
      failure.value = const AppFailure(
        kind: FailureKind.validation,
        message: 'Choose the vehicle and describe the theft.',
      );
      return false;
    }
    busy.value = true;
    failure.value = null;
    try {
      activeIncident.value = await _repository.reportIncident(
        IncidentReport(
          incidentType: theftIncidentType,
          vehicleId: vehicleId,
          description: description.trim(),
          latitude: latitude,
          longitude: longitude,
        ),
      );
      status.value = ViewStatus.success;
      return true;
    } on AppFailure catch (error) {
      failure.value = error;
      status.value = ViewStatus.error;
      return false;
    } finally {
      busy.value = false;
    }
  }

  /// Asks for immobilization on [incidentId]. Returns true when the request was accepted and is waiting for a
  /// supervisor. When it is not, [failure] says why; an uncertain outcome must not be repeated automatically.
  Future<bool> requestImmobilization(
    String incidentId, {
    required String description,
  }) async {
    if (busy.value) {
      return false;
    }
    busy.value = true;
    failure.value = null;
    try {
      final result = await _repository.executeAction(
        incidentId,
        actionCode: immobilizationAction,
        description: description.trim(),
      );
      pendingRequest.value = result.request;
      return result.approvalRequired && !result.executed;
    } on AppFailure catch (error) {
      failure.value = error;
      return false;
    } finally {
      busy.value = false;
    }
  }

  Future<void> loadTheftIncidents(String vehicleId) async {
    status.value = ViewStatus.loading;
    try {
      final page = await _repository.listIncidents(
        IncidentQuery(
          incidentType: theftIncidentType,
          vehicleId: vehicleId,
          size: 50,
        ),
      );
      theftIncidents.assignAll(page.items);
      status.value = theftIncidents.isEmpty
          ? ViewStatus.empty
          : ViewStatus.success;
    } on AppFailure catch (error) {
      failure.value = error;
      status.value = ViewStatus.error;
    }
  }
}
