import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json_reader.dart';
import '../../domain/entities/vehicle.dart';
import '../models/vehicle_dto.dart';

/// HTTP calls of the fleet service. Returns DTOs only.
class VehicleRemoteDataSource {
  const VehicleRemoteDataSource(this._api);

  final ApiClient _api;

  /// `GET /fleet-service/api/v1/vehicles`. At most one of [plateNumber], [vehicleModel] and [vin] is sent.
  Future<PageResult<VehicleDto>> search(
    VehicleQuery query, {
    String? plateNumber,
    String? vehicleModel,
    String? vin,
  }) async {
    final body = await _api.get(
      ApiEndpoints.vehicles,
      query: {
        'plateNumber': plateNumber,
        'vehicleModel': vehicleModel,
        'vin': vin,
        'customerId': query.customerId,
        'branchId': query.branchId,
        'groupId': query.groupId,
        'fleetId': query.fleetId,
        'driverId': query.driverId,
        'lifecycleStatus': query.lifecycleStatus,
        'trackingStatus': query.trackingStatus,
        'page': query.page,
        'size': query.size,
        'sort': query.sort.gatewayValue,
      },
    );
    return JsonReader.page(body, VehicleDto.fromJson, context: 'vehicle list');
  }

  Future<VehicleDto> get(String id) async {
    final json = JsonReader.asObject(
      await _api.get(ApiEndpoints.vehicle(id)),
      context: 'vehicle',
    );
    return VehicleDto.fromJson(json);
  }

  Future<VehicleStatusDto> status(String id) async {
    final json = JsonReader.asObject(
      await _api.get(ApiEndpoints.vehicleStatus(id)),
      context: 'vehicle status',
    );
    return VehicleStatusDto.fromJson(json);
  }

  /// `null` when the vehicle has no driver assigned (the gateway answers with an empty body).
  Future<DriverAssignmentDto?> currentDriver(String id) async {
    final body = await _api.get(ApiEndpoints.vehicleDriver(id));
    if (body == null) {
      return null;
    }
    return DriverAssignmentDto.fromJson(
      JsonReader.asObject(body, context: 'current driver'),
    );
  }

  Future<PageResult<DriverAssignmentDto>> driverHistory(
    String id, {
    required int page,
    required int size,
  }) async {
    final body = await _api.get(
      ApiEndpoints.vehicleDriverHistory(id),
      query: {'page': page, 'size': size},
    );
    return JsonReader.page(
      body,
      DriverAssignmentDto.fromJson,
      context: 'driver history',
    );
  }
}
