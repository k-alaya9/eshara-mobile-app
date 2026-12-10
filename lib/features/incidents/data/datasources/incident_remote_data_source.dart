import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/interceptors/auth_interceptor.dart';
import '../../../../core/network/json_reader.dart';
import '../../domain/entities/incident.dart';
import '../models/incident_dto.dart';

/// Incident provider calls. Every mutation is flagged `noAutoRetry`: after a timeout or a lost connection the outcome
/// is unknown, and only the user may decide to send it again.
class IncidentRemoteDataSource {
  const IncidentRemoteDataSource(this._api);

  final ApiClient _api;

  static const _mutation = {AuthInterceptor.noAutoRetryKey: true};

  Future<PageResult<IncidentDto>> list(IncidentQuery query) async {
    final body = await _api.get(
      ApiEndpoints.incidents,
      query: {
        'status': query.status,
        'severity': query.severity,
        'incidentType': query.incidentType,
        'vehicleId': query.vehicleId,
        'driverId': query.driverId,
        'customerId': query.customerId,
        'fleetId': query.fleetId,
        'from': query.from,
        'to': query.to,
        'claimed': query.claimed,
        'page': query.page,
        'size': query.size,
        'sort': 'createdAt,desc',
      },
    );
    return JsonReader.page(
      body,
      IncidentDto.fromJson,
      context: 'incident list',
    );
  }

  Future<IncidentDto> get(String id) async {
    final json = JsonReader.asObject(
      await _api.get(ApiEndpoints.incident(id)),
      context: 'incident',
    );
    return IncidentDto.fromJson(json);
  }

  Future<IncidentDto> mutate(String path, {Object? body}) async {
    final json = JsonReader.asObject(
      await _api.post(path, body: body, extra: _mutation),
      context: 'incident',
    );
    return IncidentDto.fromJson(json);
  }

  Future<IncidentDto> report(IncidentReport report) async {
    final json = JsonReader.asObject(
      await _api.post(
        ApiEndpoints.incidents,
        body: {
          'incidentType': report.incidentType,
          'vehicleId': report.vehicleId,
          'description': report.description,
          if (report.latitude != null) 'latitude': report.latitude,
          if (report.longitude != null) 'longitude': report.longitude,
        },
        extra: _mutation,
      ),
      context: 'created incident',
    );
    return IncidentDto.fromJson(json);
  }

  Future<ActionResultDto> executeAction(
    String incidentId, {
    required String actionCode,
    String? description,
    Map<String, Object?>? metadata,
  }) async {
    final json = JsonReader.asObject(
      await _api.post(
        ApiEndpoints.incidentActionsOf(incidentId),
        body: {
          'actionCode': actionCode,
          'description': ?description,
          'metadata': ?metadata,
        },
        extra: _mutation,
      ),
      context: 'action result',
    );
    return ActionResultDto.fromJson(json);
  }

  Future<JsonMap> shareLocation(
    String incidentId, {
    required double latitude,
    required double longitude,
    required String channel,
    required String recipient,
  }) async {
    final json = JsonReader.asObject(
      await _api.post(
        ApiEndpoints.incidentShareLocation(incidentId),
        body: {
          'latitude': latitude,
          'longitude': longitude,
          'channel': channel,
          'recipient': recipient,
        },
        extra: _mutation,
      ),
      context: 'shared location',
    );
    return json;
  }

  Future<PageResult<JsonMap>> incidentTypes({
    required int page,
    required int size,
  }) async {
    final body = await _api.get(
      ApiEndpoints.incidentTypes,
      query: {
        'status': 'ACTIVE',
        'page': page,
        'size': size,
        'sort': 'code,asc',
      },
    );
    return JsonReader.page(body, (json) => json, context: 'incident types');
  }

  Future<PageResult<JsonMap>> actions({
    required int page,
    required int size,
  }) async {
    final body = await _api.get(
      ApiEndpoints.incidentActions,
      query: {
        'status': 'ACTIVE',
        'page': page,
        'size': size,
        'sort': 'code,asc',
      },
    );
    return JsonReader.page(body, (json) => json, context: 'incident actions');
  }

  /// Actions allowed for one incident type. The gateway answers with a bare array.
  Future<List<JsonMap>> actionsOfType(String typeId) async {
    final body = await _api.get(ApiEndpoints.incidentTypeActions(typeId));
    final list = JsonReader.asList(body, context: 'incident type actions');
    return [
      for (final entry in list)
        JsonReader.asObject(entry, context: 'incident type actions'),
    ];
  }
}
