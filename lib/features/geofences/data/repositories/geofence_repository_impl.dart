import '../../../../core/network/json_reader.dart';
import '../../domain/entities/geofence.dart';
import '../../domain/repositories/geofence_repository.dart';
import '../datasources/geofence_remote_data_source.dart';

class GeofenceRepositoryImpl implements GeofenceRepository {
  GeofenceRepositoryImpl({required this.remote});

  final GeofenceRemoteDataSource remote;

  @override
  Future<PageResult<Geofence>> listGeofences(GeofenceQuery query) async {
    final page = await remote.list(query);
    return PageResult<Geofence>(
      items: [for (final dto in page.items) dto.toEntity()],
      page: page.page,
      size: page.size,
      totalElements: page.totalElements,
      totalPages: page.totalPages,
    );
  }

  @override
  Future<Geofence> getGeofence(String id) async =>
      (await remote.get(id)).toEntity();

  @override
  Future<List<GeofenceRule>> getRules(
    String geofenceId, {
    bool includeArchived = false,
  }) async {
    final page = await remote.rules(
      geofenceId,
      includeArchived: includeArchived,
    );
    return [for (final dto in page.items) dto.toEntity()];
  }

  @override
  Future<List<GeofenceAssignment>> getAssignments(
    String geofenceId, {
    bool includeRemoved = false,
  }) async {
    final page = await remote.assignments(
      geofenceId,
      includeRemoved: includeRemoved,
    );
    return [for (final dto in page.items) dto.toEntity()];
  }

  @override
  Future<PageResult<GeofenceEvent>> searchEvents(
    GeofenceEventQuery query,
  ) async {
    final page = await remote.events(query);
    return PageResult<GeofenceEvent>(
      items: [for (final dto in page.items) dto.toEntity()],
      page: page.page,
      size: page.size,
      totalElements: page.totalElements,
      totalPages: page.totalPages,
    );
  }
}
