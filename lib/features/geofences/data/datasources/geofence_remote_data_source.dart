import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json_reader.dart';
import '../../domain/entities/geofence.dart';
import '../models/geofence_dto.dart';

class GeofenceRemoteDataSource {
  const GeofenceRemoteDataSource(this._api);

  final ApiClient _api;

  Future<PageResult<GeofenceDto>> list(GeofenceQuery query) async {
    final body = await _api.get(
      ApiEndpoints.geofences,
      query: {
        'companyId': query.companyId,
        'customerId': query.customerId,
        'type': query.type,
        'category': query.category,
        'status': query.status,
        'code': query.code,
        'name': query.name,
        'page': query.page,
        'size': query.size,
        'sort': 'name,asc',
      },
    );
    return JsonReader.page(
      body,
      GeofenceDto.fromJson,
      context: 'geofence list',
    );
  }

  Future<GeofenceDto> get(String id) async {
    final json = JsonReader.asObject(
      await _api.get(ApiEndpoints.geofence(id)),
      context: 'geofence',
    );
    return GeofenceDto.fromJson(json);
  }

  Future<PageResult<GeofenceRuleDto>> rules(
    String geofenceId, {
    required bool includeArchived,
  }) async {
    final body = await _api.get(
      ApiEndpoints.geofenceRules(geofenceId),
      query: {'includeArchived': includeArchived},
    );
    return JsonReader.page(
      body,
      GeofenceRuleDto.fromJson,
      context: 'geofence rules',
    );
  }

  Future<PageResult<GeofenceAssignmentDto>> assignments(
    String geofenceId, {
    required bool includeRemoved,
  }) async {
    final body = await _api.get(
      ApiEndpoints.geofenceAssignments(geofenceId),
      query: {'includeRemoved': includeRemoved},
    );
    return JsonReader.page(
      body,
      GeofenceAssignmentDto.fromJson,
      context: 'geofence assignments',
    );
  }

  Future<PageResult<GeofenceEventDto>> events(GeofenceEventQuery query) async {
    final body = await _api.get(
      ApiEndpoints.geofenceEvents,
      query: {
        'vehicleId': query.vehicleId,
        'driverId': query.driverId,
        'geofenceId': query.geofenceId,
        'ruleId': query.ruleId,
        'eventType': query.eventType,
        'from': query.from,
        'to': query.to,
        'page': query.page,
        'size': query.size,
        'sort': 'occurredAt,desc',
      },
    );
    return JsonReader.page(
      body,
      GeofenceEventDto.fromJson,
      context: 'geofence events',
    );
  }
}
