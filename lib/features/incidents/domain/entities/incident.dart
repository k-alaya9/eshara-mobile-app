/// Status of an incident. The raw value is kept on [Incident.statusRaw]; unknown values map to [unknown].
enum IncidentStatus {
  newIncident,
  acknowledged,
  inProgress,
  actionPending,
  escalated,
  resolved,
  closed,
  falsePositive,
  unknown;

  static IncidentStatus fromRaw(String? raw) => switch (raw?.toUpperCase()) {
    'NEW' => newIncident,
    'ACKNOWLEDGED' => acknowledged,
    'IN_PROGRESS' => inProgress,
    'ACTION_PENDING' => actionPending,
    'ESCALATED' => escalated,
    'RESOLVED' => resolved,
    'CLOSED' => closed,
    'FALSE_POSITIVE' => falsePositive,
    _ => unknown,
  };
}

/// Status of a request for an action that needs a supervisor's approval.
enum ActionRequestStatus {
  pending,
  approved,
  rejected,
  unknown;

  static ActionRequestStatus fromRaw(String? raw) =>
      switch (raw?.toUpperCase()) {
        'PENDING' => pending,
        'APPROVED' => approved,
        'REJECTED' => rejected,
        _ => unknown,
      };
}

/// A step of the incident's response plan.
class IncidentStep {
  const IncidentStep({
    required this.sequence,
    this.action,
    this.statusRaw,
    this.dueAt,
    this.startedAt,
    this.completedAt,
    this.completedBy,
  });

  final int sequence;
  final String? action;
  final String? statusRaw;
  final DateTime? dueAt;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final String? completedBy;
}

/// One entry of the incident timeline. The timeline is append-only on the server.
class IncidentTimelineEntry {
  const IncidentTimelineEntry({
    required this.action,
    this.id,
    this.performedBy,
    this.performedAt,
    this.description,
    this.reason,
    this.actionCode,
    this.fromAssignee,
    this.toAssignee,
  });

  /// The event name as the backend sends it (`CREATED`, `CLAIMED`, `NOTE_ADDED`, …).
  final String action;
  final String? id;
  final String? performedBy;
  final DateTime? performedAt;
  final String? description;
  final String? reason;
  final String? actionCode;
  final String? fromAssignee;
  final String? toAssignee;
}

/// A request to run an action that waits for supervisor approval (for example `IMMOBILIZATION_REQUEST`).
class ActionRequest {
  const ActionRequest({
    required this.id,
    required this.actionCode,
    required this.status,
    this.statusRaw,
    this.requestedBy,
    this.requestedAt,
    this.decidedBy,
    this.decidedAt,
    this.decisionComment,
    this.description,
  });

  final String id;
  final String actionCode;
  final ActionRequestStatus status;
  final String? statusRaw;
  final String? requestedBy;
  final DateTime? requestedAt;
  final String? decidedBy;
  final DateTime? decidedAt;
  final String? decisionComment;
  final String? description;

  bool get isPending => status == ActionRequestStatus.pending;
}

/// The service-level agreement of an incident. [breached] is derived from the due time, not sent by the server.
class IncidentSla {
  const IncidentSla({this.state, this.nextDueAt});

  final String? state;
  final DateTime? nextDueAt;
}

class Incident {
  const Incident({
    required this.id,
    required this.incidentType,
    required this.status,
    this.statusRaw,
    this.incidentNumber,
    this.typeName,
    this.severity,
    this.vehicleId,
    this.driverId,
    this.companyId,
    this.claimedBy,
    this.assignedTo,
    this.latitude,
    this.longitude,
    this.description,
    this.detectedAt,
    this.closedAt,
    this.updatedAt,
    this.falsePositiveReason,
    this.resolution,
    this.reviewDecision,
    this.escalationLevel,
    this.alertCode,
    this.responsePlanName,
    this.sla,
    this.steps = const [],
    this.timeline = const [],
    this.allowedActions = const [],
    this.actionRequests = const [],
  });

  final String id;
  final String? incidentNumber;
  final String incidentType;
  final String? typeName;
  final IncidentStatus status;
  final String? statusRaw;
  final String? severity;
  final String? vehicleId;
  final String? driverId;
  final String? companyId;
  final String? claimedBy;
  final String? assignedTo;
  final double? latitude;
  final double? longitude;
  final String? description;
  final DateTime? detectedAt;
  final DateTime? closedAt;
  final DateTime? updatedAt;
  final String? falsePositiveReason;
  final String? resolution;
  final String? reviewDecision;
  final String? escalationLevel;
  final String? alertCode;
  final String? responsePlanName;
  final IncidentSla? sla;
  final List<IncidentStep> steps;
  final List<IncidentTimelineEntry> timeline;

  /// Action codes the backend allows on this incident right now.
  final List<String> allowedActions;
  final List<ActionRequest> actionRequests;

  bool get isClaimed => claimedBy != null;

  bool get isClosed =>
      status == IncidentStatus.closed || status == IncidentStatus.falsePositive;

  bool get isTheft => incidentType.toUpperCase() == 'THEFT';

  /// Requests that still wait for a supervisor.
  List<ActionRequest> get pendingActionRequests =>
      actionRequests.where((r) => r.isPending).toList();
}

/// Result of asking the backend to run an action. When [approvalRequired] is true, nothing was executed: the request
/// waits for a supervisor.
class ActionExecutionResult {
  const ActionExecutionResult({
    required this.executed,
    required this.approvalRequired,
    required this.incident,
    this.request,
  });

  final bool executed;
  final bool approvalRequired;
  final Incident incident;
  final ActionRequest? request;
}

/// An incident type from the catalogue (for example `THEFT`).
class IncidentTypeRef {
  const IncidentTypeRef({
    required this.id,
    required this.code,
    this.name,
    this.status,
  });

  final String id;
  final String code;
  final String? name;
  final String? status;
}

/// An action in the catalogue (for example `CONTACT_DRIVER` or `IMMOBILIZATION_REQUEST`).
class IncidentActionRef {
  const IncidentActionRef({
    required this.id,
    required this.code,
    this.name,
    this.kind,
    this.status,
  });

  final String id;
  final String code;
  final String? name;
  final String? kind;
  final String? status;
}

/// The filters of the incident queue. [claimed] is `false` for unclaimed incidents only. [page] is zero-based.
class IncidentQuery {
  const IncidentQuery({
    this.status,
    this.severity,
    this.incidentType,
    this.vehicleId,
    this.driverId,
    this.customerId,
    this.fleetId,
    this.from,
    this.to,
    this.claimed,
    this.page = 0,
    this.size = 20,
  });

  final String? status;
  final String? severity;
  final String? incidentType;
  final String? vehicleId;
  final String? driverId;
  final String? customerId;
  final String? fleetId;
  final String? from;
  final String? to;
  final bool? claimed;
  final int page;
  final int size;

  IncidentQuery copyWith({
    String? status,
    String? severity,
    String? incidentType,
    String? vehicleId,
    String? driverId,
    String? customerId,
    String? fleetId,
    String? from,
    String? to,
    bool? claimed,
    int? page,
    int? size,
  }) {
    return IncidentQuery(
      status: status ?? this.status,
      severity: severity ?? this.severity,
      incidentType: incidentType ?? this.incidentType,
      vehicleId: vehicleId ?? this.vehicleId,
      driverId: driverId ?? this.driverId,
      customerId: customerId ?? this.customerId,
      fleetId: fleetId ?? this.fleetId,
      from: from ?? this.from,
      to: to ?? this.to,
      claimed: claimed ?? this.claimed,
      page: page ?? this.page,
      size: size ?? this.size,
    );
  }
}

/// A manually reported incident.
class IncidentReport {
  const IncidentReport({
    required this.incidentType,
    required this.vehicleId,
    required this.description,
    this.latitude,
    this.longitude,
  });

  final String incidentType;
  final String vehicleId;
  final String description;
  final double? latitude;
  final double? longitude;
}

/// The Google Maps link produced by the share-location action.
class SharedLocation {
  const SharedLocation({required this.url});

  final String url;
}
