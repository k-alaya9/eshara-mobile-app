import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/core/network/json_reader.dart';
import 'package:fleet_platform_mobile/features/commands/domain/entities/vehicle_command.dart';
import 'package:fleet_platform_mobile/features/commands/domain/repositories/command_repository.dart';

/// The catalogue of the S06 design, plus the entries the phone must not offer.
List<CommandType> demoCommandTypes() => const [
  CommandType(
    code: 'REQUEST_LOCATION',
    name: 'طلب موقع',
    requiresApproval: false,
    safetyCritical: false,
  ),
  CommandType(
    code: 'DOOR_LOCK',
    name: 'قفل الأبواب',
    requiresApproval: false,
    safetyCritical: false,
  ),
  CommandType(
    code: 'ENGINE_STOP',
    name: 'إيقاف المحرك',
    category: 'SENSITIVE',
    requiresApproval: true,
    safetyCritical: true,
  ),
  CommandType(code: 'REBOOT_DEVICE', name: 'إعادة تشغيل الجهاز'),
  CommandType(code: 'BUZZER_ON', name: 'تشغيل الزمور', enabled: false),
];

VehicleCommand demoCommand({
  required String id,
  String vehicleId = '1',
  String type = 'REQUEST_LOCATION',
  String status = 'COMPLETED',
  Duration age = const Duration(hours: 2),
  bool? safetyCritical,
  String? resultCode,
  String? resultDetail,
}) {
  final created = DateTime.now().toUtc().subtract(age);
  return VehicleCommand(
    id: id,
    vehicleId: vehicleId,
    commandType: type,
    status: CommandStatus.fromRaw(status),
    statusRaw: status,
    safetyCritical: safetyCritical,
    createdAt: created,
    finishedAt: CommandStatus.fromRaw(status).isFinal
        ? created.add(const Duration(seconds: 20))
        : null,
    resultCode: resultCode,
    resultDetail: resultDetail,
  );
}

/// A [CommandRepository] in memory. Submissions are recorded with their key and token; [submitFailures] are thrown
/// first, one per submission.
class FakeCommandRepository implements CommandRepository {
  FakeCommandRepository({
    List<CommandType>? types,
    List<VehicleCommand>? commands,
  }) : types = types ?? demoCommandTypes(),
       commands = commands ?? [];

  List<CommandType> types;
  List<VehicleCommand> commands;
  final List<AppFailure> submitFailures = [];
  final List<({String vehicleId, String key, CommandRequest request})>
  submissions = [];
  int getCalls = 0;

  /// Thrown by the list while set (no connection, say).
  AppFailure? listFailure;

  /// What [getCommand] answers next for a command id (the device moving it along).
  final Map<String, String> nextStatus = {};

  @override
  Future<List<CommandType>> listCommandTypes() async => types;

  @override
  Future<VehicleCommand> submitCommand(
    String vehicleId, {
    required String idempotencyKey,
    required CommandRequest request,
  }) async {
    submissions.add((
      vehicleId: vehicleId,
      key: idempotencyKey,
      request: request,
    ));
    if (submitFailures.isNotEmpty) {
      throw submitFailures.removeAt(0);
    }
    final existing = commands
        .where((c) => c.id == 'k-$idempotencyKey')
        .firstOrNull;
    if (existing != null) {
      return existing;
    }
    final created = VehicleCommand(
      id: 'k-$idempotencyKey',
      vehicleId: vehicleId,
      commandType: request.commandType,
      status: CommandStatus.queued,
      statusRaw: 'QUEUED',
      createdAt: DateTime.now().toUtc(),
    );
    commands.insert(0, created);
    return created;
  }

  @override
  Future<VehicleCommand> getCommand(String id) async {
    getCalls++;
    final index = commands.indexWhere((c) => c.id == id);
    if (index < 0) {
      throw const AppFailure(
        kind: FailureKind.notFound,
        message: 'not found',
        statusCode: 404,
      );
    }
    final next = nextStatus.remove(id);
    if (next != null) {
      final old = commands[index];
      commands[index] = VehicleCommand(
        id: old.id,
        vehicleId: old.vehicleId,
        commandType: old.commandType,
        status: CommandStatus.fromRaw(next),
        statusRaw: next,
        createdAt: old.createdAt,
        safetyCritical: old.safetyCritical,
        finishedAt: DateTime.now().toUtc(),
      );
    }
    return commands[index];
  }

  @override
  Future<PageResult<VehicleCommand>> listVehicleCommands(
    String vehicleId, {
    int page = 0,
    int size = 20,
  }) async {
    if (listFailure case final failure?) {
      throw failure;
    }
    final all = commands.where((c) => c.vehicleId == vehicleId).toList();
    final items = all.skip(page * size).take(size).toList();
    return PageResult(
      items: items,
      page: page,
      size: size,
      totalElements: all.length,
      totalPages: all.isEmpty ? 1 : (all.length / size).ceil(),
    );
  }

  @override
  Future<List<JsonMap>> listCommandTemplates() => _unexpected();

  @override
  Future<List<CommandAuditEntry>> getAudit(String id) => _unexpected();

  @override
  Future<PageResult<VehicleCommand>> listCommands({
    String? status,
    int page = 0,
    int size = 20,
  }) => _unexpected();

  @override
  Future<VehicleCommand> approveCommand(String id, {String? comment}) =>
      _unexpected();

  @override
  Future<VehicleCommand> rejectCommand(String id, {required String reason}) =>
      _unexpected();

  @override
  Future<VehicleCommand> cancelCommand(String id, {required String reason}) =>
      _unexpected();

  static Future<T> _unexpected<T>() =>
      throw UnimplementedError('not used by the customer command screens');
}
