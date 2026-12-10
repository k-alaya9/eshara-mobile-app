import '../../../../core/errors/app_failure.dart';
import '../../../../core/network/json_reader.dart';
import '../../domain/entities/trip.dart';

/// A trip from `trip-service` (`GET /trip-service/trips/{id}` and list items). The gateway answered 503 for this
/// service when the contract was last checked, so the field names come from the report row and the Postman
/// request bodies, and are read defensively. Verify them once the service is up.
class TripDto {
  const TripDto({
    required this.id,
    required this.vehicleId,
    this.status,
    this.origin,
    this.driverId,
    this.driverName,
    this.startTime,
    this.endTime,
    this.distanceKm,
    this.durationMinutes,
    this.idleMinutes,
    this.averageSpeedKmh,
    this.maxSpeedKmh,
    this.stopCount,
  });

  factory TripDto.fromJson(JsonMap json) {
    final id =
        JsonReader.string(json, 'id') ?? JsonReader.string(json, 'tripId');
    final vehicleId = JsonReader.string(json, 'vehicleId');
    if (id == null || vehicleId == null) {
      throw AppFailure.malformed('trip');
    }
    return TripDto(
      id: id,
      vehicleId: vehicleId,
      status: JsonReader.string(json, 'status'),
      origin: JsonReader.string(json, 'origin'),
      driverId: JsonReader.string(json, 'driverId'),
      driverName: JsonReader.string(json, 'driverName'),
      startTime:
          JsonReader.dateTime(json, 'startTime') ??
          JsonReader.dateTime(json, 'tripTime') ??
          JsonReader.dateTime(json, 'plannedStartTime'),
      endTime: JsonReader.dateTime(json, 'endTime'),
      distanceKm: JsonReader.number(json, 'distanceKm'),
      durationMinutes: JsonReader.number(json, 'durationMinutes'),
      idleMinutes: JsonReader.number(json, 'idleMinutes'),
      averageSpeedKmh: JsonReader.number(json, 'averageSpeedKmh'),
      maxSpeedKmh: JsonReader.number(json, 'maxSpeedKmh'),
      stopCount: JsonReader.integer(json, 'stops'),
    );
  }

  final String id;
  final String vehicleId;
  final String? status;
  final String? origin;
  final String? driverId;
  final String? driverName;
  final DateTime? startTime;
  final DateTime? endTime;
  final double? distanceKm;
  final double? durationMinutes;
  final double? idleMinutes;
  final double? averageSpeedKmh;
  final double? maxSpeedKmh;
  final int? stopCount;

  Trip toEntity() => Trip(
    id: id,
    vehicleId: vehicleId,
    status: TripStatus.fromRaw(status),
    statusRaw: status,
    origin: origin,
    driverId: driverId,
    driverName: driverName,
    startTime: startTime,
    endTime: endTime,
    distanceKm: distanceKm,
    durationMinutes: durationMinutes,
    idleMinutes: idleMinutes,
    averageSpeedKmh: averageSpeedKmh,
    maxSpeedKmh: maxSpeedKmh,
    stopCount: stopCount,
  );
}

/// One row of `GET /reports/api/v1/reports/trips` (verified against the gateway by the web client).
class TripReportRowDto {
  const TripReportRowDto({
    required this.tripId,
    required this.vehicleId,
    this.tripNumber,
    this.vehiclePlate,
    this.driverId,
    this.driverName,
    this.status,
    this.startTime,
    this.endTime,
    this.distanceKm,
    this.durationMinutes,
    this.idleMinutes,
    this.averageSpeedKmh,
    this.maxSpeedKmh,
    this.stops,
  });

  factory TripReportRowDto.fromJson(JsonMap json) {
    final tripId = JsonReader.string(json, 'tripId');
    final vehicleId = JsonReader.string(json, 'vehicleId');
    if (tripId == null || vehicleId == null) {
      throw AppFailure.malformed('trip report');
    }
    return TripReportRowDto(
      tripId: tripId,
      vehicleId: vehicleId,
      tripNumber: JsonReader.string(json, 'tripNumber'),
      vehiclePlate: JsonReader.string(json, 'vehiclePlate'),
      driverId: JsonReader.string(json, 'driverId'),
      driverName: JsonReader.string(json, 'driverName'),
      status: JsonReader.string(json, 'status'),
      startTime: JsonReader.dateTime(json, 'startTime'),
      endTime: JsonReader.dateTime(json, 'endTime'),
      distanceKm: JsonReader.number(json, 'distanceKm'),
      durationMinutes: JsonReader.number(json, 'durationMinutes'),
      idleMinutes: JsonReader.number(json, 'idleMinutes'),
      averageSpeedKmh: JsonReader.number(json, 'averageSpeedKmh'),
      maxSpeedKmh: JsonReader.number(json, 'maxSpeedKmh'),
      stops: JsonReader.integer(json, 'stops'),
    );
  }

  final String tripId;
  final String vehicleId;
  final String? tripNumber;
  final String? vehiclePlate;
  final String? driverId;
  final String? driverName;
  final String? status;
  final DateTime? startTime;
  final DateTime? endTime;
  final double? distanceKm;
  final double? durationMinutes;
  final double? idleMinutes;
  final double? averageSpeedKmh;
  final double? maxSpeedKmh;
  final int? stops;

  Trip toEntity() => Trip(
    id: tripId,
    tripNumber: tripNumber,
    vehicleId: vehicleId,
    vehiclePlate: vehiclePlate,
    driverId: driverId,
    driverName: driverName,
    status: TripStatus.fromRaw(status),
    statusRaw: status,
    startTime: startTime,
    endTime: endTime,
    distanceKm: distanceKm,
    durationMinutes: durationMinutes,
    idleMinutes: idleMinutes,
    averageSpeedKmh: averageSpeedKmh,
    maxSpeedKmh: maxSpeedKmh,
    stopCount: stops,
    source: TripSource.reportService,
  );
}

/// One point of the playback route. The point's fields are the same as a tracking position.
class RoutePointDto {
  const RoutePointDto({
    required this.latitude,
    required this.longitude,
    this.speedKmh,
    this.headingDegrees,
    this.ignition,
    this.recordedAt,
  });

  factory RoutePointDto.fromJson(JsonMap json) {
    final latitude =
        JsonReader.number(json, 'latitude') ?? JsonReader.number(json, 'lat');
    final longitude =
        JsonReader.number(json, 'longitude') ?? JsonReader.number(json, 'lon');
    if (latitude == null || longitude == null) {
      throw AppFailure.malformed('route point');
    }
    return RoutePointDto(
      latitude: latitude,
      longitude: longitude,
      speedKmh:
          JsonReader.number(json, 'speed') ??
          JsonReader.number(json, 'speedKmh'),
      headingDegrees:
          JsonReader.number(json, 'heading') ??
          JsonReader.number(json, 'course'),
      ignition: JsonReader.boolean(json, 'ignition'),
      recordedAt:
          JsonReader.dateTime(json, 'recordedAt') ??
          JsonReader.dateTime(json, 'timestamp'),
    );
  }

  final double latitude;
  final double longitude;
  final double? speedKmh;
  final double? headingDegrees;
  final bool? ignition;
  final DateTime? recordedAt;

  RoutePoint toEntity() => RoutePoint(
    latitude: latitude,
    longitude: longitude,
    speedKmh: speedKmh,
    headingDegrees: headingDegrees,
    ignition: ignition,
    recordedAt: recordedAt,
  );
}

/// One stop of a trip.
class StopDto {
  const StopDto({
    this.startedAt,
    this.endedAt,
    this.durationSeconds,
    this.latitude,
    this.longitude,
  });

  factory StopDto.fromJson(JsonMap json) {
    return StopDto(
      startedAt:
          JsonReader.dateTime(json, 'startTime') ??
          JsonReader.dateTime(json, 'startedAt'),
      endedAt:
          JsonReader.dateTime(json, 'endTime') ??
          JsonReader.dateTime(json, 'endedAt'),
      durationSeconds: JsonReader.number(json, 'durationSeconds'),
      latitude: JsonReader.number(json, 'latitude'),
      longitude: JsonReader.number(json, 'longitude'),
    );
  }

  final DateTime? startedAt;
  final DateTime? endedAt;
  final double? durationSeconds;
  final double? latitude;
  final double? longitude;

  TripStop toEntity() => TripStop(
    startedAt: startedAt,
    endedAt: endedAt,
    durationSeconds: durationSeconds,
    latitude: latitude,
    longitude: longitude,
  );
}

/// One timeline entry of a trip.
class TimelineEventDto {
  const TimelineEventDto({
    required this.action,
    this.occurredAt,
    this.description,
  });

  factory TimelineEventDto.fromJson(JsonMap json) {
    final action = JsonReader.string(json, 'action');
    if (action == null) {
      throw AppFailure.malformed('trip timeline');
    }
    return TimelineEventDto(
      action: action,
      occurredAt:
          JsonReader.dateTime(json, 'occurredAt') ??
          JsonReader.dateTime(json, 'createdAt'),
      description: JsonReader.firstString(json, const [
        'description',
        'message',
      ]),
    );
  }

  final String action;
  final DateTime? occurredAt;
  final String? description;

  TripEvent toEntity() => TripEvent(
    action: action,
    occurredAt: occurredAt,
    description: description,
  );
}
