import '../../../../core/network/json_reader.dart';
import '../entities/incident.dart';

/// Incidents, their lifecycle and their actions. Each method maps to one endpoint of the incident provider.
///
/// Permissions are enforced by the server. A refused action throws `forbidden`, a wrong state throws `conflict` or
/// `validation`, and the failure code (for example `INCIDENT_ALREADY_CLAIMED`) is kept on the `AppFailure`.
abstract interface class IncidentRepository {
  Future<PageResult<Incident>> listIncidents(IncidentQuery query);

  Future<Incident> getIncident(String id);

  Future<Incident> reportIncident(IncidentReport report);

  Future<Incident> claimIncident(String id);

  Future<Incident> verifyIncident(String id, {String? notes});

  /// Runs an action. Actions that need approval return with [ActionExecutionResult.approvalRequired] set and nothing
  /// executed.
  Future<ActionExecutionResult> executeAction(
    String incidentId, {
    required String actionCode,
    String? description,
    Map<String, Object?>? metadata,
  });

  Future<Incident> approveActionRequest(
    String incidentId,
    String requestId, {
    String? comment,
  });

  Future<Incident> rejectActionRequest(
    String incidentId,
    String requestId, {
    required String reason,
  });

  Future<Incident> escalateIncident(
    String id, {
    required String target,
    String? toUserId,
    required String reason,
  });

  Future<Incident> assignIncident(
    String id, {
    required String assigneeId,
    required String reason,
  });

  Future<Incident> resolveIncident(String id, {required String resolution});

  Future<Incident> reviewIncident(
    String id, {
    required String decision,
    String? comment,
  });

  Future<Incident> closeIncident(String id, {String? comment});

  Future<Incident> reopenIncident(String id, {required String reason});

  Future<Incident> markFalsePositive(String id, {required String reason});

  Future<Incident> addNote(String id, {required String note});

  Future<SharedLocation> shareLocation(
    String id, {
    required double latitude,
    required double longitude,
    required String channel,
    required String recipient,
  });

  Future<PageResult<IncidentTypeRef>> listIncidentTypes({
    int page = 0,
    int size = 50,
  });

  Future<PageResult<IncidentActionRef>> listActions({
    int page = 0,
    int size = 50,
  });

  Future<List<IncidentActionRef>> getActionsOfType(String typeId);
}
