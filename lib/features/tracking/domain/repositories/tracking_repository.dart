import '../../../../core/realtime/realtime_client.dart';
import '../entities/vehicle_location.dart';

/// Vehicle positions: the latest known position over REST and live updates over the realtime link.
abstract interface class TrackingRepository {
  /// The latest position the server holds. Null when the vehicle has never reported one.
  Future<VehicleLocation?> latestLocation(String vehicleId);

  /// Starts the realtime link if it is not running, and subscribes to [vehicleIds]. Duplicate ids are ignored.
  Future<void> watchVehicles(Iterable<String> vehicleIds);

  /// Removes vehicles from the live subscription. The link stays open for the others.
  void unwatchVehicles(Iterable<String> vehicleIds);

  /// Live positions of one vehicle. Cancelling the subscription unsubscribes the vehicle, so no listener outlives
  /// its screen.
  Stream<VehicleLocation> liveLocations(String vehicleId);

  /// Connection state of the realtime link.
  Stream<RealtimeState> get connectionStates;

  RealtimeState get connectionState;

  Future<void> stopRealtime();
}
