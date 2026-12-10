import '../../../../core/network/json_reader.dart';
import '../entities/geofence.dart';

/// Geofences, their rules, assignments and events. Read-only: the contract has create and edit endpoints, but
/// geofence administration is not in this app's scope yet.
abstract interface class GeofenceRepository {
  Future<PageResult<Geofence>> listGeofences(GeofenceQuery query);

  Future<Geofence> getGeofence(String id);

  Future<List<GeofenceRule>> getRules(
    String geofenceId, {
    bool includeArchived = false,
  });

  Future<List<GeofenceAssignment>> getAssignments(
    String geofenceId, {
    bool includeRemoved = false,
  });

  Future<PageResult<GeofenceEvent>> searchEvents(GeofenceEventQuery query);
}
