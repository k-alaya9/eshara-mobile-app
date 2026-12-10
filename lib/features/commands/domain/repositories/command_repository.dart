import '../../../../core/network/json_reader.dart';
import '../entities/vehicle_command.dart';

/// Vehicle commands and their approvals.
///
/// Permissions are enforced by the server: a self-approval is refused with 403, and a command the device cannot run
/// is refused with 404 or 422. Nothing here is retried automatically, and a sensitive command is never replayed by
/// the app. Use [submitCommand] with the same key only when the user asks for it.
abstract interface class CommandRepository {
  Future<List<CommandType>> listCommandTypes();

  /// The command templates as raw catalogue entries (protocol code and command type), for screens that need them.
  Future<List<JsonMap>> listCommandTemplates();

  /// Submits a command. The same [idempotencyKey] always returns the same request, so a key generated once per user
  /// intent makes a deliberate resend safe.
  Future<VehicleCommand> submitCommand(
    String vehicleId, {
    required String idempotencyKey,
    required CommandRequest request,
  });

  Future<VehicleCommand> getCommand(String id);

  Future<List<CommandAuditEntry>> getAudit(String id);

  Future<PageResult<VehicleCommand>> listVehicleCommands(
    String vehicleId, {
    int page = 0,
    int size = 20,
  });

  Future<PageResult<VehicleCommand>> listCommands({
    String? status,
    int page = 0,
    int size = 20,
  });

  Future<VehicleCommand> approveCommand(String id, {String? comment});

  Future<VehicleCommand> rejectCommand(String id, {required String reason});

  Future<VehicleCommand> cancelCommand(String id, {required String reason});
}
