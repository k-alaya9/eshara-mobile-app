/// Lifecycle of a vehicle command. The raw value is kept on [VehicleCommand.statusRaw]: the backend may add states.
enum CommandStatus {
  pendingApproval,
  approved,
  queued,
  sent,
  acknowledged,
  completed,
  rejected,
  failed,
  timeout,
  cancelled,
  expired,
  unknown;

  static CommandStatus fromRaw(String? raw) => switch (raw?.toUpperCase()) {
    'REQUESTED' || 'PENDING_APPROVAL' => pendingApproval,
    'APPROVED' => approved,
    'QUEUED' => queued,
    'SENT' => sent,
    'ACKNOWLEDGED' => acknowledged,
    'COMPLETED' => completed,
    'REJECTED' => rejected,
    'FAILED' => failed,
    'TIMEOUT' => timeout,
    'CANCELLED' => cancelled,
    'EXPIRED' => expired,
    _ => unknown,
  };

  /// No further change is expected from the device or the approver.
  bool get isFinal => switch (this) {
    completed || rejected || failed || timeout || cancelled || expired => true,
    _ => false,
  };
}

/// A command the backend offers, from the catalogue. [requiresApproval] and [safetyCritical] come from the server.
class CommandType {
  const CommandType({
    required this.code,
    this.name,
    this.category,
    this.requiresApproval,
    this.safetyCritical,
    this.description,
    this.requiresReauthentication,
    this.enabled,
  });

  final String code;
  final String? name;
  final String? description;
  final String? category;
  final bool? requiresApproval;
  final bool? safetyCritical;

  /// The command needs the user's password again before it is sent (`requiresReauthentication`).
  final bool? requiresReauthentication;

  /// False when the catalogue has the type switched off.
  final bool? enabled;

  bool get isSensitive => category?.toUpperCase() == 'SENSITIVE';
}

class VehicleCommand {
  const VehicleCommand({
    required this.id,
    required this.vehicleId,
    required this.commandType,
    required this.status,
    required this.statusRaw,
    this.reason,
    this.category,
    this.requestedBy,
    this.requiresApproval,
    this.safetyCritical,
    this.createdAt,
    this.updatedAt,
    this.approvalDecision,
    this.approvalDecidedBy,
    this.approvalComment,
    this.approvalExpiresAt,
    this.resultCode,
    this.resultDetail,
    this.finishedAt,
    this.queuedAt,
    this.sentAt,
    this.acknowledgedAt,
  });

  final String id;
  final String vehicleId;
  final String commandType;
  final CommandStatus status;
  final String? statusRaw;
  final String? reason;
  final String? category;
  final String? requestedBy;
  final bool? requiresApproval;
  final bool? safetyCritical;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// `APPROVED` or `REJECTED`, once a supervisor decided.
  final String? approvalDecision;
  final String? approvalDecidedBy;
  final String? approvalComment;
  final DateTime? approvalExpiresAt;
  final String? resultCode;
  final String? resultDetail;
  final DateTime? finishedAt;
  final DateTime? queuedAt;
  final DateTime? sentAt;
  final DateTime? acknowledgedAt;

  bool get isAwaitingApproval => status == CommandStatus.pendingApproval;
}

class CommandAuditEntry {
  const CommandAuditEntry({
    required this.action,
    this.fromStatus,
    this.toStatus,
    this.actor,
    this.createdAt,
    this.detail,
  });

  final String action;
  final String? fromStatus;
  final String? toStatus;
  final String? actor;
  final DateTime? createdAt;
  final String? detail;
}

/// What the user asked for. The idempotency key is not part of it: the controller owns that.
class CommandRequest {
  const CommandRequest({
    required this.commandType,
    required this.reason,
    this.parameters = const {},
    this.reauthToken,
  });

  final String commandType;
  final String reason;
  final Map<String, Object?> parameters;

  /// The one-time token of the password check, sent as `X-Reauth-Token`. Never logged.
  final String? reauthToken;
}
