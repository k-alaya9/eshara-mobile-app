import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json_reader.dart';
import '../models/location_dto.dart';

class TrackingRemoteDataSource {
  const TrackingRemoteDataSource(this._api);

  final ApiClient _api;

  /// `GET /tracking-service/tracking/vehicle/{id}`. Throws `notFound` when the vehicle has no position yet.
  Future<TrackingDto> latestLocation(String vehicleId) async {
    final json = JsonReader.asObject(
      await _api.get(ApiEndpoints.trackingVehicle(vehicleId)),
      context: 'latest location',
    );
    return TrackingDto.fromJson(json);
  }
}
