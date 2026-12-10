import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/core/network/json_reader.dart';
import 'package:fleet_platform_mobile/features/alerts/domain/entities/alert.dart';
import 'package:fleet_platform_mobile/features/alerts/domain/repositories/alert_repository.dart';
import 'package:fleet_platform_mobile/features/trips/domain/entities/trip.dart';
import 'package:fleet_platform_mobile/features/trips/domain/repositories/trip_repository.dart';

PageResult<T> _page<T>(List<T> all, int page, int size) {
  final items = all.skip(page * size).take(size).toList();
  return PageResult<T>(
    items: items,
    page: page,
    size: size,
    totalElements: all.length,
    totalPages: all.isEmpty ? 0 : (all.length / size).ceil(),
  );
}

/// An [AlertRepository] over a scripted list.
class FakeAlertRepository implements AlertRepository {
  FakeAlertRepository([List<AlertOccurrence>? alerts])
    : alerts = alerts ?? demoAlerts();

  List<AlertOccurrence> alerts;
  AppFailure? failure;
  final List<AlertQuery> queries = [];

  @override
  Future<PageResult<AlertOccurrence>> listAlerts(AlertQuery query) async {
    queries.add(query);
    final error = failure;
    if (error != null) {
      throw error;
    }
    // The server filters on the vehicle, so the fake does too.
    final matching = [
      for (final alert in alerts)
        if (query.vehicleId == null || alert.vehicleId == query.vehicleId)
          alert,
    ];
    return _page(matching, query.page, query.size);
  }

  @override
  Future<AlertOccurrence> getAlert(String id) async {
    final found = alerts.where((a) => a.id == id).firstOrNull;
    if (found == null) {
      throw const AppFailure(
        kind: FailureKind.notFound,
        message: 'not found',
        statusCode: 404,
        code: 'ALERT_NOT_FOUND',
      );
    }
    return found;
  }

  @override
  Future<AlertOccurrence> acknowledgeAlert(String id) => getAlert(id);

  @override
  Future<AlertOccurrence> linkAlertToIncident(
    String alertId,
    String incidentId,
  ) => getAlert(alertId);

  @override
  Future<AlertOccurrence> resolveAlert(
    String id, {
    required String resolution,
  }) => getAlert(id);

  @override
  Future<PageResult<AlertType>> listAlertTypes({
    int page = 0,
    int size = 50,
  }) async => _page(
    const [
      AlertType(
        id: 't1',
        code: 'GEOFENCE_FORBIDDEN',
        name: 'دخول منطقة ممنوعة',
      ),
      AlertType(id: 't2', code: 'SPEEDING', name: 'تجاوز السرعة'),
      AlertType(id: 't3', code: 'LOW_BATTERY', name: 'بطارية الجهاز منخفضة'),
      AlertType(id: 't4', code: 'AFTER_HOURS', name: 'حركة خارج الدوام'),
    ],
    page,
    size,
  );
}

/// The alerts of the M14 design: three today, one yesterday.
List<AlertOccurrence> demoAlerts() {
  final now = DateTime.now().toUtc();
  final today = DateTime.now();
  final midday = DateTime(today.year, today.month, today.day, 12).toUtc();
  final todayAt = now.isBefore(midday) ? now : midday;
  return [
    AlertOccurrence(
      id: 'a1',
      code: 'GEOFENCE_FORBIDDEN',
      status: AlertStatus.open,
      statusRaw: 'OPEN',
      severity: 'HIGH',
      vehicleId: '1',
      driverId: 'd-1',
      detectedAt: todayAt.subtract(const Duration(minutes: 1)),
      incidentId: '91',
      latitude: 33.51,
      longitude: 36.29,
      speedKmh: 62,
    ),
    AlertOccurrence(
      id: 'a2',
      code: 'AFTER_HOURS',
      status: AlertStatus.open,
      statusRaw: 'OPEN',
      severity: 'CRITICAL',
      vehicleId: '2',
      detectedAt: todayAt.subtract(const Duration(minutes: 20)),
    ),
    AlertOccurrence(
      id: 'a3',
      code: 'LOW_BATTERY',
      status: AlertStatus.open,
      statusRaw: 'OPEN',
      severity: 'MEDIUM',
      vehicleId: '5',
      detectedAt: todayAt.subtract(const Duration(minutes: 40)),
    ),
    AlertOccurrence(
      id: 'a4',
      code: 'SPEEDING',
      status: AlertStatus.resolved,
      statusRaw: 'RESOLVED',
      severity: 'HIGH',
      vehicleId: '1',
      detectedAt: todayAt.subtract(const Duration(days: 1)),
      measuredValue: 118,
      occurrenceCount: 2,
    ),
  ];
}

/// A [TripRepository] over scripted trips and a scripted playback.
class FakeTripRepository implements TripRepository {
  List<Trip> trips = demoTrips();
  TripTotals? totals = const TripTotals(distanceKm: 142, drivingHours: 4.63);
  TripPlayback playback = demoPlayback();
  AppFailure? failure;
  final List<TripQuery> queries = [];

  @override
  Future<TripListResult> searchTrips(TripQuery query) async {
    queries.add(query);
    final error = failure;
    if (error != null) {
      throw error;
    }
    return TripListResult(
      page: _page(trips, query.page, query.size),
      source: TripSource.reportService,
      totals: totals,
    );
  }

  @override
  Future<TripPlayback> getPlayback(String tripId, {int limit = 3000}) async {
    final error = failure;
    if (error != null) {
      throw error;
    }
    return playback;
  }

  @override
  Future<Trip> getTrip(String id) async => trips.firstWhere((t) => t.id == id);

  @override
  Future<Trip?> getActiveTrip(String vehicleId) async => null;

  @override
  Future<PageResult<TripEvent>> getTimeline(
    String tripId, {
    int page = 0,
    int size = 100,
  }) async => _page(const <TripEvent>[], page, size);

  @override
  Future<List<TripStop>> getStops(String tripId) async => const [];

  @override
  Future<List<RoutePoint>> getRoute(
    String tripId, {
    int intervalSeconds = 10,
    int limit = 2000,
    String? from,
    String? to,
  }) async => playback.points;
}

List<Trip> demoTrips() {
  final today = DateTime.now();
  DateTime at(int hour, int minute) =>
      DateTime(today.year, today.month, today.day, hour, minute).toUtc();
  return [
    Trip(
      id: 't2',
      tripNumber: 'TR-2',
      vehicleId: '1',
      vehiclePlate: '668-2093',
      status: TripStatus.completed,
      startTime: at(8, 10),
      endTime: at(8, 41),
      distanceKm: 14.2,
      durationMinutes: 31,
      maxSpeedKmh: 104,
      stopCount: 1,
      source: TripSource.reportService,
    ),
    Trip(
      id: 't1',
      tripNumber: 'TR-1',
      vehicleId: '1',
      vehiclePlate: '668-2093',
      status: TripStatus.completed,
      startTime: at(7, 2),
      endTime: at(7, 48),
      distanceKm: 21.6,
      durationMinutes: 46,
      source: TripSource.reportService,
    ),
  ];
}

/// A 31-minute route with a 15-minute signal gap and a 3-minute stop.
TripPlayback demoPlayback() {
  final start = DateTime.utc(2026, 11, 10, 5, 10);
  RoutePoint point(int minute, double lat, double speed) => RoutePoint(
    latitude: lat,
    longitude: 36.27 + minute / 1000,
    speedKmh: speed,
    recordedAt: start.add(Duration(minutes: minute)),
  );
  return TripPlayback(
    points: [
      point(0, 33.50, 10),
      point(4, 33.505, 48),
      point(6, 33.51, 110),
      point(8, 33.512, 60),
      point(24, 33.52, 50),
      point(31, 33.53, 0),
    ],
    events: [
      TripTimelineEvent(
        type: 'STOP_STARTED',
        at: start.add(const Duration(minutes: 9)),
        latitude: 33.513,
        longitude: 36.279,
        durationSeconds: 180,
      ),
      TripTimelineEvent(
        type: 'SPEED_LIMIT_EXCEEDED',
        at: start.add(const Duration(minutes: 6)),
        speedKmh: 110,
        speedLimitKmh: 100,
      ),
    ],
  );
}
