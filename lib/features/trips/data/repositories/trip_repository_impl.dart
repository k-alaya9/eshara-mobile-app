import '../../../../core/errors/app_failure.dart';
import '../../../../core/network/json_reader.dart';
import '../../domain/entities/trip.dart';
import '../../domain/repositories/trip_repository.dart';
import '../datasources/trip_remote_data_source.dart';

class TripRepositoryImpl implements TripRepository {
  TripRepositoryImpl({required this.remote});

  final TripRemoteDataSource remote;

  /// The trip report is the paged, totalled read model of the same `trips` table, and the list the web shows
  /// (INTEGRATION_CONTRACT §8.2). It needs `REPORT_READ` besides `TRIP_READ`: a user without it, or a report
  /// service that is down, gets the trip service's list instead.
  @override
  Future<TripListResult> searchTrips(TripQuery query) async {
    try {
      final report = await remote.searchTripReportWithTotals(query);
      return TripListResult(
        source: TripSource.reportService,
        page: _mapPage(report.page, (dto) => dto.toEntity()),
        totals: report.totals,
      );
    } on AppFailure catch (failure) {
      if (failure.kind != FailureKind.forbidden &&
          failure.kind != FailureKind.serviceUnavailable) {
        rethrow;
      }
      final result = await remote.searchTrips(query);
      return TripListResult(
        source: TripSource.tripService,
        page: _mapPage(result, (dto) => dto.toEntity()),
      );
    }
  }

  @override
  Future<Trip> getTrip(String id) async =>
      (await remote.getTrip(id)).toEntity();

  @override
  Future<Trip?> getActiveTrip(String vehicleId) async =>
      (await remote.activeTrip(vehicleId))?.toEntity();

  @override
  Future<PageResult<TripEvent>> getTimeline(
    String tripId, {
    int page = 0,
    int size = 100,
  }) async {
    final result = await remote.timeline(tripId, page: page, size: size);
    return _mapPage(result, (dto) => dto.toEntity());
  }

  @override
  Future<List<TripStop>> getStops(String tripId) async {
    final stops = await remote.stops(tripId);
    return [for (final stop in stops) stop.toEntity()];
  }

  @override
  Future<TripPlayback> getPlayback(String tripId, {int limit = 3000}) =>
      remote.playbackDetails(tripId, limit: limit);

  @override
  Future<List<RoutePoint>> getRoute(
    String tripId, {
    int intervalSeconds = 10,
    int limit = 2000,
    String? from,
    String? to,
  }) async {
    final points = await remote.playback(
      tripId,
      intervalSeconds: intervalSeconds,
      limit: limit,
      from: from,
      to: to,
    );
    return [for (final point in points) point.toEntity()];
  }

  static PageResult<T> _mapPage<D, T>(
    PageResult<D> source,
    T Function(D dto) map,
  ) {
    return PageResult<T>(
      items: [for (final dto in source.items) map(dto)],
      page: source.page,
      size: source.size,
      totalElements: source.totalElements,
      totalPages: source.totalPages,
    );
  }
}
