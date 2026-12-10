import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/json_reader.dart';
import '../domain/offline_map.dart';

/// The read-only map calls of `map-service` (maps guide 2026-11-17). Every call carries the user's token; failures
/// arrive as `AppFailure` (`MAP-009`: nothing published, `403`: no `MAP_READ`).
class MapRemoteDataSource {
  MapRemoteDataSource(ApiClient api) : _apiOf = (() => api);

  /// The client is resolved on the first call, so an app with no API configured still starts.
  MapRemoteDataSource.lazy(this._apiOf);

  final ApiClient Function() _apiOf;
  ApiClient get _api => _apiOf();

  Future<List<MapCountry>> countries() async {
    final body = await _api.get(ApiEndpoints.mapCountries);
    return [
      for (final row in JsonReader.asList(body, context: 'map countries'))
        if (row is Map<String, dynamic>) ?MapCountry.tryFrom(row),
    ];
  }

  Future<MapManifest> manifest(String country) async =>
      MapManifest.parse(await _api.get(ApiEndpoints.mapManifest(country)));
}
