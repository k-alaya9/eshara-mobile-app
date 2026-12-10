import '../../../../core/errors/app_failure.dart';
import '../../../../core/network/json_reader.dart';
import '../../domain/entities/incident.dart';

/// An incident as the incident provider returns it. The list and the detail share the same shape; the detail adds
/// steps, timeline, allowed actions and action requests, which are read only when present.
class IncidentDto {
  const IncidentDto({
    required this.id,
    required this.incidentType,
    this.fields = const {},
  });

  factory IncidentDto.fromJson(JsonMap json) {
    final id = JsonReader.string(json, 'id');
    final type = JsonReader.firstString(json, const ['incidentType', 'type']);
    if (id == null || type == null) {
      throw AppFailure.malformed('incident');
    }
    return IncidentDto(id: id, incidentType: type, fields: json);
  }

  final String id;
  final String incidentType;
  final JsonMap fields;

  Incident toEntity() {
    final json = fields;
    final statusRaw = JsonReader.string(json, 'status');
    final responsePlan = JsonReader.optionalObject(json, 'responsePlan');
    final sla = JsonReader.optionalObject(json, 'sla');
    final location = JsonReader.optionalObject(json, 'location');
    return Incident(
      id: id,
      incidentNumber: JsonReader.string(json, 'incidentNumber'),
      incidentType: incidentType,
      typeName: JsonReader.string(json, 'typeName'),
      status: IncidentStatus.fromRaw(statusRaw),
      statusRaw: statusRaw,
      severity: JsonReader.string(json, 'severity'),
      vehicleId: JsonReader.string(json, 'vehicleId'),
      driverId: JsonReader.string(json, 'driverId'),
      companyId: JsonReader.firstString(json, const [
        'companyId',
        'customerId',
      ]),
      claimedBy: JsonReader.string(json, 'claimedBy'),
      assignedTo: JsonReader.string(json, 'assignedTo'),
      latitude:
          JsonReader.number(json, 'latitude') ??
          (location == null ? null : JsonReader.number(location, 'latitude')),
      longitude:
          JsonReader.number(json, 'longitude') ??
          (location == null ? null : JsonReader.number(location, 'longitude')),
      description: JsonReader.string(json, 'description'),
      detectedAt:
          JsonReader.dateTime(json, 'detectedAt') ??
          JsonReader.dateTime(json, 'createdAt'),
      closedAt: JsonReader.dateTime(json, 'closedAt'),
      updatedAt: JsonReader.dateTime(json, 'updatedAt'),
      falsePositiveReason: JsonReader.string(json, 'falsePositiveReason'),
      resolution: JsonReader.string(json, 'resolution'),
      reviewDecision: JsonReader.string(json, 'reviewDecision'),
      escalationLevel: JsonReader.string(json, 'escalationLevel'),
      alertCode: JsonReader.string(json, 'alertCode'),
      responsePlanName: responsePlan == null
          ? null
          : JsonReader.string(responsePlan, 'name'),
      sla: sla == null
          ? null
          : IncidentSla(
              state: JsonReader.string(sla, 'state'),
              nextDueAt: JsonReader.dateTime(sla, 'nextDueAt'),
            ),
      steps: _steps(json['steps']),
      timeline: _timeline(json['timeline']),
      allowedActions: _actionCodes(json['allowedActions']),
      actionRequests: _requests(json['actionRequests']),
    );
  }

  static List<IncidentStep> _steps(Object? value) {
    if (value is! List) {
      return const [];
    }
    return [
      for (final entry in value)
        if (entry is JsonMap)
          IncidentStep(
            sequence: JsonReader.integer(entry, 'sequence') ?? 0,
            action: JsonReader.string(entry, 'action'),
            statusRaw: JsonReader.string(entry, 'status'),
            dueAt: JsonReader.dateTime(entry, 'dueAt'),
            startedAt: JsonReader.dateTime(entry, 'startedAt'),
            completedAt: JsonReader.dateTime(entry, 'completedAt'),
            completedBy: JsonReader.string(entry, 'completedBy'),
          ),
    ];
  }

  static List<IncidentTimelineEntry> _timeline(Object? value) {
    if (value is! List) {
      return const [];
    }
    return [
      for (final entry in value)
        if (entry is JsonMap && JsonReader.string(entry, 'action') != null)
          IncidentTimelineEntry(
            id: JsonReader.string(entry, 'id'),
            action: JsonReader.string(entry, 'action')!,
            performedBy: JsonReader.string(entry, 'performedBy'),
            performedAt: JsonReader.dateTime(entry, 'performedAt'),
            description: JsonReader.string(entry, 'description'),
            reason: JsonReader.string(entry, 'reason'),
            actionCode: JsonReader.string(entry, 'actionCode'),
            fromAssignee: JsonReader.string(entry, 'fromAssignee'),
            toAssignee: JsonReader.string(entry, 'toAssignee'),
          ),
    ];
  }

  /// Allowed actions come as codes or as objects with `actionCode` / `code`.
  static List<String> _actionCodes(Object? value) {
    if (value is! List) {
      return const [];
    }
    final codes = <String>[];
    for (final entry in value) {
      if (entry is String && entry.isNotEmpty) {
        codes.add(entry);
      } else if (entry is JsonMap) {
        final code = JsonReader.firstString(entry, const [
          'actionCode',
          'code',
        ]);
        if (code != null) {
          codes.add(code);
        }
      }
    }
    return codes;
  }

  static List<ActionRequest> _requests(Object? value) {
    if (value is! List) {
      return const [];
    }
    return [
      for (final entry in value)
        if (entry is JsonMap && JsonReader.string(entry, 'id') != null)
          ActionRequest(
            id: JsonReader.string(entry, 'id')!,
            actionCode: JsonReader.string(entry, 'actionCode') ?? '',
            status: ActionRequestStatus.fromRaw(
              JsonReader.string(entry, 'status'),
            ),
            statusRaw: JsonReader.string(entry, 'status'),
            requestedBy: JsonReader.string(entry, 'requestedBy'),
            requestedAt: JsonReader.dateTime(entry, 'requestedAt'),
            decidedBy: JsonReader.string(entry, 'decidedBy'),
            decidedAt: JsonReader.dateTime(entry, 'decidedAt'),
            decisionComment: JsonReader.string(entry, 'decisionComment'),
            description: JsonReader.string(entry, 'description'),
          ),
    ];
  }
}

/// `POST …/actions`: `{ executed, approvalRequired, incident, request }`.
class ActionResultDto {
  const ActionResultDto({
    required this.executed,
    required this.approvalRequired,
    required this.incident,
    this.request,
  });

  factory ActionResultDto.fromJson(JsonMap json) {
    final incident = JsonReader.optionalObject(json, 'incident');
    if (incident == null) {
      throw AppFailure.malformed('action result');
    }
    final request = JsonReader.optionalObject(json, 'request');
    return ActionResultDto(
      executed: JsonReader.boolean(json, 'executed') ?? false,
      approvalRequired: JsonReader.boolean(json, 'approvalRequired') ?? false,
      incident: IncidentDto.fromJson(incident),
      request: request == null ? null : _actionRequestOf(request),
    );
  }

  final bool executed;
  final bool approvalRequired;
  final IncidentDto incident;
  final ActionRequest? request;
}

ActionRequest _actionRequestOf(JsonMap json) {
  final parsed = IncidentDto._requests([json]);
  if (parsed.isEmpty) {
    throw AppFailure.malformed('action request');
  }
  return parsed.single;
}
