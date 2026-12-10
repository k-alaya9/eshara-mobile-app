import '../../../../core/errors/app_failure.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json_reader.dart';
import '../../domain/entities/incident.dart';
import '../../domain/repositories/incident_repository.dart';
import '../datasources/incident_remote_data_source.dart';

class IncidentRepositoryImpl implements IncidentRepository {
  IncidentRepositoryImpl({required this.remote});

  final IncidentRemoteDataSource remote;

  @override
  Future<PageResult<Incident>> listIncidents(IncidentQuery query) async {
    final page = await remote.list(query);
    return PageResult<Incident>(
      items: [for (final dto in page.items) dto.toEntity()],
      page: page.page,
      size: page.size,
      totalElements: page.totalElements,
      totalPages: page.totalPages,
    );
  }

  @override
  Future<Incident> getIncident(String id) async =>
      (await remote.get(id)).toEntity();

  @override
  Future<Incident> reportIncident(IncidentReport report) async {
    _requireText(report.description, 'description');
    _requireText(report.vehicleId, 'vehicleId');
    return (await remote.report(report)).toEntity();
  }

  @override
  Future<Incident> claimIncident(String id) async {
    return (await remote.mutate(ApiEndpoints.incidentClaim(id))).toEntity();
  }

  @override
  Future<Incident> verifyIncident(String id, {String? notes}) async {
    return (await remote.mutate(
      ApiEndpoints.incidentVerify(id),
      body: {'notes': notes ?? ''},
    )).toEntity();
  }

  @override
  Future<ActionExecutionResult> executeAction(
    String incidentId, {
    required String actionCode,
    String? description,
    Map<String, Object?>? metadata,
  }) async {
    _requireText(actionCode, 'actionCode');
    final result = await remote.executeAction(
      incidentId,
      actionCode: actionCode,
      description: description,
      metadata: metadata,
    );
    return ActionExecutionResult(
      executed: result.executed,
      approvalRequired: result.approvalRequired,
      incident: result.incident.toEntity(),
      request: result.request,
    );
  }

  @override
  Future<Incident> approveActionRequest(
    String incidentId,
    String requestId, {
    String? comment,
  }) async {
    final path = ApiEndpoints.incidentActionRequest(
      incidentId,
      requestId,
      'approve',
    );
    return (await remote.mutate(
      path,
      body: {'comment': comment ?? ''},
    )).toEntity();
  }

  @override
  Future<Incident> rejectActionRequest(
    String incidentId,
    String requestId, {
    required String reason,
  }) async {
    _requireText(reason, 'reason');
    final path = ApiEndpoints.incidentActionRequest(
      incidentId,
      requestId,
      'reject',
    );
    return (await remote.mutate(path, body: {'reason': reason})).toEntity();
  }

  @override
  Future<Incident> escalateIncident(
    String id, {
    required String target,
    String? toUserId,
    required String reason,
  }) async {
    _requireText(reason, 'reason');
    return (await remote.mutate(
      ApiEndpoints.incidentEscalate(id),
      body: {'target': target, 'toUserId': ?toUserId, 'reason': reason},
    )).toEntity();
  }

  @override
  Future<Incident> assignIncident(
    String id, {
    required String assigneeId,
    required String reason,
  }) async {
    return (await remote.mutate(
      ApiEndpoints.incidentAssign(id),
      body: {'assigneeId': assigneeId, 'reason': reason},
    )).toEntity();
  }

  @override
  Future<Incident> resolveIncident(
    String id, {
    required String resolution,
  }) async {
    _requireText(resolution, 'resolution');
    return (await remote.mutate(
      ApiEndpoints.incidentResolve(id),
      body: {'resolution': resolution},
    )).toEntity();
  }

  @override
  Future<Incident> reviewIncident(
    String id, {
    required String decision,
    String? comment,
  }) async {
    return (await remote.mutate(
      ApiEndpoints.incidentReview(id),
      body: {'decision': decision, 'comment': ?comment},
    )).toEntity();
  }

  @override
  Future<Incident> closeIncident(String id, {String? comment}) async {
    return (await remote.mutate(
      ApiEndpoints.incidentClose(id),
      body: {'comment': comment ?? ''},
    )).toEntity();
  }

  @override
  Future<Incident> reopenIncident(String id, {required String reason}) async {
    _requireText(reason, 'reason');
    return (await remote.mutate(
      ApiEndpoints.incidentReopen(id),
      body: {'reason': reason},
    )).toEntity();
  }

  @override
  Future<Incident> markFalsePositive(
    String id, {
    required String reason,
  }) async {
    _requireText(reason, 'reason');
    return (await remote.mutate(
      ApiEndpoints.incidentFalsePositive(id),
      body: {'reason': reason},
    )).toEntity();
  }

  @override
  Future<Incident> addNote(String id, {required String note}) async {
    _requireText(note, 'note');
    return (await remote.mutate(
      ApiEndpoints.incidentNotes(id),
      body: {'note': note},
    )).toEntity();
  }

  @override
  Future<SharedLocation> shareLocation(
    String id, {
    required double latitude,
    required double longitude,
    required String channel,
    required String recipient,
  }) async {
    final json = await remote.shareLocation(
      id,
      latitude: latitude,
      longitude: longitude,
      channel: channel,
      recipient: recipient,
    );
    final url = JsonReader.string(json, 'url');
    if (url == null) {
      throw AppFailure.malformed('shared location');
    }
    return SharedLocation(url: url);
  }

  @override
  Future<PageResult<IncidentTypeRef>> listIncidentTypes({
    int page = 0,
    int size = 50,
  }) async {
    final result = await remote.incidentTypes(page: page, size: size);
    return PageResult<IncidentTypeRef>(
      items: [for (final json in result.items) _typeOf(json)],
      page: result.page,
      size: result.size,
      totalElements: result.totalElements,
      totalPages: result.totalPages,
    );
  }

  @override
  Future<PageResult<IncidentActionRef>> listActions({
    int page = 0,
    int size = 50,
  }) async {
    final result = await remote.actions(page: page, size: size);
    return PageResult<IncidentActionRef>(
      items: [for (final json in result.items) _actionOf(json)],
      page: result.page,
      size: result.size,
      totalElements: result.totalElements,
      totalPages: result.totalPages,
    );
  }

  @override
  Future<List<IncidentActionRef>> getActionsOfType(String typeId) async {
    final items = await remote.actionsOfType(typeId);
    return [for (final json in items) _actionOf(json)];
  }

  static IncidentTypeRef _typeOf(JsonMap json) {
    final id = JsonReader.string(json, 'id');
    final code = JsonReader.string(json, 'code');
    if (id == null || code == null) {
      throw AppFailure.malformed('incident type');
    }
    return IncidentTypeRef(
      id: id,
      code: code,
      name: JsonReader.string(json, 'name'),
      status: JsonReader.string(json, 'status'),
    );
  }

  static IncidentActionRef _actionOf(JsonMap json) {
    final id =
        JsonReader.string(json, 'id') ?? JsonReader.string(json, 'actionId');
    final code = JsonReader.firstString(json, const ['code', 'actionCode']);
    if (id == null || code == null) {
      throw AppFailure.malformed('incident action');
    }
    return IncidentActionRef(
      id: id,
      code: code,
      name: JsonReader.string(json, 'name'),
      kind: JsonReader.string(json, 'kind'),
      status: JsonReader.string(json, 'status'),
    );
  }

  static void _requireText(String value, String field) {
    if (value.trim().isEmpty) {
      throw AppFailure(
        kind: FailureKind.validation,
        message: 'The $field is required.',
        fields: {field: 'required'},
      );
    }
  }
}
