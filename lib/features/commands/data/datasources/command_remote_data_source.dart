import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/interceptors/auth_interceptor.dart';
import '../../../../core/network/json_reader.dart';
import '../models/command_dto.dart';

/// Command service calls. Mutations carry `noAutoRetry`, and the submission carries an `Idempotency-Key`: the
/// server returns the same request for a repeated key, so a deliberate resend is safe while an automatic one is not.
class CommandRemoteDataSource {
  const CommandRemoteDataSource(this._api);

  final ApiClient _api;

  static const _mutation = {AuthInterceptor.noAutoRetryKey: true};

  /// The catalogue is a bare array.
  Future<List<JsonMap>> commandTypes() async {
    final list = JsonReader.asList(
      await _api.get(ApiEndpoints.commandTypes),
      context: 'command types',
    );
    return [
      for (final entry in list)
        JsonReader.asObject(entry, context: 'command types'),
    ];
  }

  Future<List<JsonMap>> commandTemplates() async {
    final list = JsonReader.asList(
      await _api.get(ApiEndpoints.commandTemplates),
      context: 'command templates',
    );
    return [
      for (final entry in list)
        JsonReader.asObject(entry, context: 'command templates'),
    ];
  }

  Future<VehicleCommandDto> submit(
    String vehicleId, {
    required String idempotencyKey,
    required String commandType,
    required String reason,
    Map<String, Object?> parameters = const {},
    String? reauthToken,
  }) async {
    final json = JsonReader.asObject(
      await _api.post(
        ApiEndpoints.vehicleCommands(vehicleId),
        headers: {
          'Idempotency-Key': idempotencyKey,
          'X-Reauth-Token': ?reauthToken,
        },
        body: {
          'commandType': commandType,
          if (reason.trim().isNotEmpty) 'reason': reason.trim(),
          if (parameters.isNotEmpty) 'parameters': parameters,
        },
        extra: _mutation,
      ),
      context: 'command',
    );
    return VehicleCommandDto.fromJson(json);
  }

  Future<VehicleCommandDto> get(String id) async {
    final json = JsonReader.asObject(
      await _api.get(ApiEndpoints.command(id)),
      context: 'command',
    );
    return VehicleCommandDto.fromJson(json);
  }

  /// The audit trail is a bare array.
  Future<List<JsonMap>> audit(String id) async {
    final list = JsonReader.asList(
      await _api.get(ApiEndpoints.commandAudit(id)),
      context: 'command audit',
    );
    return [
      for (final entry in list)
        JsonReader.asObject(entry, context: 'command audit'),
    ];
  }

  Future<PageResult<VehicleCommandDto>> listForVehicle(
    String vehicleId, {
    required int page,
    required int size,
  }) async {
    final body = await _api.get(
      ApiEndpoints.vehicleCommands(vehicleId),
      query: {'page': page, 'size': size},
    );
    return JsonReader.page(
      body,
      VehicleCommandDto.fromJson,
      context: 'vehicle commands',
    );
  }

  Future<PageResult<VehicleCommandDto>> list({
    String? status,
    required int page,
    required int size,
  }) async {
    final body = await _api.get(
      ApiEndpoints.commands,
      query: {'status': status, 'page': page, 'size': size},
    );
    return JsonReader.page(
      body,
      VehicleCommandDto.fromJson,
      context: 'command list',
    );
  }

  Future<VehicleCommandDto> approve(String id, {String? comment}) async {
    final json = JsonReader.asObject(
      await _api.post(
        ApiEndpoints.commandApprove(id),
        body: comment == null ? null : {'comment': comment},
        extra: _mutation,
      ),
      context: 'approved command',
    );
    return VehicleCommandDto.fromJson(json);
  }

  Future<VehicleCommandDto> reject(String id, {required String reason}) async {
    final json = JsonReader.asObject(
      await _api.post(
        ApiEndpoints.commandReject(id),
        body: {'reason': reason},
        extra: _mutation,
      ),
      context: 'rejected command',
    );
    return VehicleCommandDto.fromJson(json);
  }

  Future<VehicleCommandDto> cancel(String id, {required String reason}) async {
    final json = JsonReader.asObject(
      await _api.post(
        ApiEndpoints.commandCancel(id),
        body: {'reason': reason},
        extra: _mutation,
      ),
      context: 'cancelled command',
    );
    return VehicleCommandDto.fromJson(json);
  }
}
