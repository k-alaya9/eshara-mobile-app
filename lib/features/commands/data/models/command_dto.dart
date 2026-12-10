import '../../../../core/errors/app_failure.dart';
import '../../../../core/network/json_reader.dart';
import '../../domain/entities/vehicle_command.dart';

/// A command request as `command-service` returns it. Field names are the ones the web client reads from the gateway.
class VehicleCommandDto {
  const VehicleCommandDto({required this.id, required this.fields});

  factory VehicleCommandDto.fromJson(JsonMap json) {
    final id = JsonReader.string(json, 'id');
    if (id == null) {
      throw AppFailure.malformed('command');
    }
    return VehicleCommandDto(id: id, fields: json);
  }

  final String id;
  final JsonMap fields;

  VehicleCommand toEntity() {
    final json = fields;
    final approval = JsonReader.optionalObject(json, 'approval');
    final statusRaw = JsonReader.string(json, 'status');
    return VehicleCommand(
      id: id,
      vehicleId: JsonReader.string(json, 'vehicleId') ?? '',
      commandType: JsonReader.string(json, 'commandType') ?? '',
      status: CommandStatus.fromRaw(statusRaw),
      statusRaw: statusRaw,
      reason: JsonReader.string(json, 'reason'),
      category: JsonReader.string(json, 'category'),
      requestedBy: JsonReader.string(json, 'requestedBy'),
      requiresApproval: JsonReader.boolean(json, 'requiresApproval'),
      safetyCritical: JsonReader.boolean(json, 'safetyCritical'),
      createdAt: JsonReader.dateTime(json, 'createdAt'),
      updatedAt: JsonReader.dateTime(json, 'updatedAt'),
      approvalDecision: approval == null
          ? null
          : JsonReader.string(approval, 'decision'),
      approvalDecidedBy: approval == null
          ? null
          : JsonReader.string(approval, 'decidedBy'),
      approvalComment: approval == null
          ? null
          : JsonReader.string(approval, 'comment'),
      approvalExpiresAt: JsonReader.dateTime(json, 'approvalExpiresAt'),
      resultCode: JsonReader.string(json, 'resultCode'),
      resultDetail: JsonReader.string(json, 'resultDetail'),
      finishedAt: JsonReader.dateTime(json, 'finishedAt'),
      queuedAt: JsonReader.dateTime(json, 'queuedAt'),
      sentAt: JsonReader.dateTime(json, 'sentAt'),
      acknowledgedAt: JsonReader.dateTime(json, 'acknowledgedAt'),
    );
  }
}

CommandType commandTypeOf(JsonMap json) {
  final code = JsonReader.firstString(json, const ['code', 'commandType']);
  if (code == null) {
    throw AppFailure.malformed('command type');
  }
  return CommandType(
    code: code,
    name: JsonReader.string(json, 'name'),
    description: JsonReader.string(json, 'description'),
    category: JsonReader.string(json, 'category'),
    requiresApproval: JsonReader.boolean(json, 'requiresApproval'),
    safetyCritical: JsonReader.boolean(json, 'safetyCritical'),
    requiresReauthentication: JsonReader.boolean(
      json,
      'requiresReauthentication',
    ),
    enabled: JsonReader.boolean(json, 'enabled'),
  );
}

CommandAuditEntry commandAuditOf(JsonMap json) {
  final action = JsonReader.string(json, 'action');
  if (action == null) {
    throw AppFailure.malformed('command audit');
  }
  return CommandAuditEntry(
    action: action,
    fromStatus: JsonReader.string(json, 'fromStatus'),
    toStatus: JsonReader.string(json, 'toStatus'),
    actor: JsonReader.string(json, 'actor'),
    createdAt: JsonReader.dateTime(json, 'createdAt'),
    detail: JsonReader.string(json, 'detail'),
  );
}
