import '../../../tracking/domain/entities/vehicle_location.dart';

enum TripStatus {
  scheduled,
  running,
  completed,
  cancelled,
  unknown;

  static TripStatus fromRaw(String? raw) => switch (raw?.toUpperCase()) {
    'SCHEDULED' => scheduled,
    'RUNNING' => running,
    'COMPLETED' => completed,
    'CANCELLED' => cancelled,
    _ => unknown,
  };
}

/// Where the trip data came from. The report service has fewer fields, so the UI must say which one it shows.
enum TripSource { tripService, reportService }

/// A trip. Fields the source did not provide are null. Trips from the report service carry no start or end
/// coordinates.
class Trip {
  const Trip({
    required this.id,
    required this.vehicleId,
    required this.status,
    this.statusRaw,
    this.tripNumber,
    this.vehiclePlate,
    this.driverId,
    this.driverName,
    this.origin,
    this.startTime,
    this.endTime,
    this.distanceKm,
    this.durationMinutes,
    this.idleMinutes,
    this.averageSpeedKmh,
    this.maxSpeedKmh,
    this.stopCount,
    this.source = TripSource.tripService,
  });

  final String id;
  final String? tripNumber;
  final String vehicleId;
  final String? vehiclePlate;
  final String? driverId;
  final String? driverName;
  final TripStatus status;
  final String? statusRaw;
  final String? origin;
  final DateTime? startTime;
  final DateTime? endTime;
  final double? distanceKm;
  final double? durationMinutes;
  final double? idleMinutes;
  final double? averageSpeedKmh;
  final double? maxSpeedKmh;
  final int? stopCount;
  final TripSource source;
}

/// One point of a route (playback).
class RoutePoint {
  const RoutePoint({
    required this.latitude,
    required this.longitude,
    this.speedKmh,
    this.headingDegrees,
    this.ignition,
    this.recordedAt,
  });

  final double latitude;
  final double longitude;
  final double? speedKmh;
  final double? headingDegrees;
  final bool? ignition;
  final DateTime? recordedAt;

  VehicleLocation toLocation(String vehicleId) => VehicleLocation(
    vehicleId: vehicleId,
    latitude: latitude,
    longitude: longitude,
    receivedAt: recordedAt ?? DateTime.now().toUtc(),
    recordedAt: recordedAt,
    speedKmh: speedKmh,
    headingDegrees: headingDegrees,
    ignition: ignition,
  );
}

/// A stop within a trip.
class TripStop {
  const TripStop({
    this.startedAt,
    this.endedAt,
    this.durationSeconds,
    this.latitude,
    this.longitude,
  });

  final DateTime? startedAt;
  final DateTime? endedAt;
  final double? durationSeconds;
  final double? latitude;
  final double? longitude;
}

/// One entry of a trip's timeline. Actions are kept as the backend names them.
class TripEvent {
  const TripEvent({required this.action, this.occurredAt, this.description});

  final String action;
  final DateTime? occurredAt;
  final String? description;
}

/// The filters of the trip list. [page] is zero-based.
class TripQuery {
  const TripQuery({
    required this.from,
    this.to,
    this.vehicleId,
    this.driverId,
    this.customerId,
    this.status = 'COMPLETED',
    this.page = 0,
    this.size = 20,
  });

  /// A day (`YYYY-MM-DD`) or an ISO-8601 instant.
  final String from;
  final String? to;
  final String? vehicleId;
  final String? driverId;
  final String? customerId;
  final String? status;
  final int page;
  final int size;

  TripQuery copyWith({
    String? from,
    String? to,
    String? vehicleId,
    String? driverId,
    String? customerId,
    String? status,
    int? page,
    int? size,
  }) {
    return TripQuery(
      from: from ?? this.from,
      to: to ?? this.to,
      vehicleId: vehicleId ?? this.vehicleId,
      driverId: driverId ?? this.driverId,
      customerId: customerId ?? this.customerId,
      status: status ?? this.status,
      page: page ?? this.page,
      size: size ?? this.size,
    );
  }
}

/// The totals of the trip report (`totals`) for the chosen period: what the M12 summary shows.
class TripTotals {
  const TripTotals({this.distanceKm, this.drivingHours, this.idleHours});

  final double? distanceKm;
  final double? drivingHours;
  final double? idleHours;
}

/// One event of a trip's playback timeline (`TimelineEventType`): stops, speeding, harsh driving.
class TripTimelineEvent {
  const TripTimelineEvent({
    required this.type,
    this.at,
    this.latitude,
    this.longitude,
    this.speedKmh,
    this.speedLimitKmh,
    this.durationSeconds,
  });

  /// `STOP_STARTED`, `SPEED_LIMIT_EXCEEDED`, `HARSH_BRAKING`, … as sent.
  final String type;
  final DateTime? at;
  final double? latitude;
  final double? longitude;
  final double? speedKmh;
  final double? speedLimitKmh;
  final double? durationSeconds;

  bool get isDrivingEvent =>
      type == 'SPEED_LIMIT_EXCEEDED' || type.startsWith('HARSH_');
}

/// `GET /trip-service/trips/{tripId}/playback`: the track and its events. [truncated] is true when the server cut the
/// track at `limit` points.
class TripPlayback {
  const TripPlayback({
    required this.points,
    this.events = const [],
    this.truncated = false,
  });

  final List<RoutePoint> points;
  final List<TripTimelineEvent> events;
  final bool truncated;
}
