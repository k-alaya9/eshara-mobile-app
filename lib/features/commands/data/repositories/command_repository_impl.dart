import '../../../../core/errors/app_failure.dart';
import '../../../../core/network/json_reader.dart';
import '../../domain/entities/vehicle_command.dart';
import '../../domain/repositories/command_repository.dart';
import '../datasources/command_remote_data_source.dart';
import '../models/command_dto.dart';

class CommandRepositoryImpl implements CommandRepository {
  CommandRepositoryImpl({required this.remote});

  final CommandRemoteDataSource remote;

  @override
  Future<List<CommandType>> listCommandTypes() async {
    final items = await remote.commandTypes();
    return [for (final json in items) commandTypeOf(json)];
  }

  @override
  Future<List<JsonMap>> listCommandTemplates() => remote.commandTemplates();

  @override
  Future<VehicleCommand> submitCommand(
    String vehicleId, {
    required String idempotencyKey,
    required CommandRequest request,
  }) async {
    final dto = await remote.submit(
      vehicleId,
      idempotencyKey: idempotencyKey,
      commandType: request.commandType,
      reason: request.reason,
      parameters: request.parameters,
      reauthToken: request.reauthToken,
    );
    return dto.toEntity();
  }

  @override
  Future<VehicleCommand> getCommand(String id) async =>
      (await remote.get(id)).toEntity();

  @override
  Future<List<CommandAuditEntry>> getAudit(String id) async {
    final items = await remote.audit(id);
    return [for (final json in items) commandAuditOf(json)];
  }

  @override
  Future<PageResult<VehicleCommand>> listVehicleCommands(
    String vehicleId, {
    int page = 0,
    int size = 20,
  }) async {
    final result = await remote.listForVehicle(
      vehicleId,
      page: page,
      size: size,
    );
    return _mapPage(result);
  }

  @override
  Future<PageResult<VehicleCommand>> listCommands({
    String? status,
    int page = 0,
    int size = 20,
  }) async {
    final result = await remote.list(status: status, page: page, size: size);
    return _mapPage(result);
  }

  @override
  Future<VehicleCommand> approveCommand(String id, {String? comment}) async {
    return (await remote.approve(id, comment: comment)).toEntity();
  }

  @override
  Future<VehicleCommand> rejectCommand(
    String id, {
    required String reason,
  }) async {
    return (await remote.reject(id, reason: _requireReason(reason))).toEntity();
  }

  @override
  Future<VehicleCommand> cancelCommand(
    String id, {
    required String reason,
  }) async {
    return (await remote.cancel(id, reason: _requireReason(reason))).toEntity();
  }

  static String _requireReason(String reason) {
    final text = reason.trim();
    if (text.isEmpty) {
      throw const AppFailure(
        kind: FailureKind.validation,
        message: 'Give a reason for this decision.',
        fields: {'reason': 'required'},
      );
    }
    return text;
  }

  static PageResult<VehicleCommand> _mapPage(
    PageResult<VehicleCommandDto> page,
  ) {
    return PageResult<VehicleCommand>(
      items: [for (final dto in page.items) dto.toEntity()],
      page: page.page,
      size: page.size,
      totalElements: page.totalElements,
      totalPages: page.totalPages,
    );
  }
}
