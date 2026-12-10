import '../../../../core/network/json_reader.dart';
import '../../../tracking/domain/entities/vehicle_location.dart';
import '../entities/trip.dart';

/// The result of a trip search and the source it came from.
class TripListResult {
  const TripListResult({required this.page, required this.source, this.totals});

  final PageResult<Trip> page;
  final TripSource source;

  /// The report's totals for the whole period. Null when the trip service answered (it has none).
  final TripTotals? totals;
}

/// Trip history, route playback and stops.
abstract interface class TripRepository {
  /// Searches the trip service. When that service is unavailable the report service answers instead, with fewer
  /// fields; [TripListResult.source] says which one answered.
  Future<TripListResult> searchTrips(TripQuery query);

  Future<Trip> getTrip(String id);

  /// The running trip of a vehicle, or null.
  Future<Trip?> getActiveTrip(String vehicleId);

  Future<PageResult<TripEvent>> getTimeline(
    String tripId, {
    int page = 0,
    int size = 100,
  });

  Future<List<TripStop>> getStops(String tripId);

  /// The track with its timeline events (stops, speeding, harsh driving), at most [limit] points.
  Future<TripPlayback> getPlayback(String tripId, {int limit = 3000});

  /// The route of a trip as ordered points. [intervalSeconds] and [limit] thin the route on the server side.
  Future<List<RoutePoint>> getRoute(
    String tripId, {
    int intervalSeconds = 10,
    int limit = 2000,
    String? from,
    String? to,
  });
}

extension RoutePointLocations on List<RoutePoint> {
  /// The route as positions for a map layer.
  List<VehicleLocation> asLocations(String vehicleId) => [
    for (final point in this) point.toLocation(vehicleId),
  ];
}
