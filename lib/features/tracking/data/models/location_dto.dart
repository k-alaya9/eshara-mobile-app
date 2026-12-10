import '../../../../core/network/json_reader.dart';
import '../../domain/entities/vehicle_location.dart';

/// The position block the gateway embeds in a vehicle (`tracking`) and returns from the status and latest-location
/// endpoints. Field names follow the web client's adapter, which was checked against the gateway.
class TrackingDto {
  const TrackingDto({
    this.latitude,
    this.longitude,
    this.speedKmh,
    this.headingDegrees,
    this.ignition,
    this.status,
    this.alertType,
    this.recordedAt,
    this.satellites,
    this.gpsValid,
    this.odometerMeters,
    this.batteryPercent,
    this.gsmPercent,
    this.externalVoltage,
  });

  factory TrackingDto.fromJson(JsonMap json) {
    return TrackingDto(
      latitude:
          JsonReader.number(json, 'latitude') ?? JsonReader.number(json, 'lat'),
      longitude:
          JsonReader.number(json, 'longitude') ??
          JsonReader.number(json, 'lon'),
      speedKmh:
          JsonReader.number(json, 'speedKmh') ??
          JsonReader.number(json, 'speed'),
      headingDegrees:
          JsonReader.number(json, 'heading') ??
          JsonReader.number(json, 'course'),
      ignition: JsonReader.boolean(json, 'ignition'),
      status: JsonReader.string(json, 'status'),
      alertType: JsonReader.string(json, 'alertType'),
      recordedAt:
          JsonReader.dateTime(json, 'deviceTime') ??
          JsonReader.dateTime(json, 'recordedAt') ??
          JsonReader.dateTime(json, 'lastTrackingAt') ??
          JsonReader.dateTime(json, 'occurredAt'),
      satellites: JsonReader.integer(json, 'satellites'),
      gpsValid: JsonReader.boolean(json, 'valid'),
      odometerMeters: JsonReader.number(json, 'odometerMeters'),
      batteryPercent: JsonReader.integer(json, 'batteryPercent'),
      gsmPercent: JsonReader.integer(json, 'gsmPercent'),
      externalVoltage: JsonReader.number(json, 'externalVoltage'),
    );
  }

  final double? latitude;
  final double? longitude;
  final double? speedKmh;
  final double? headingDegrees;
  final bool? ignition;

  /// The raw tracking status (`MOVING`, `STOPPED`, …).
  final String? status;
  final String? alertType;
  final DateTime? recordedAt;
  final int? satellites;
  final bool? gpsValid;
  final double? odometerMeters;
  final int? batteryPercent;
  final int? gsmPercent;
  final double? externalVoltage;

  /// A position exists only with both coordinates, and they must be on the globe. Otherwise null: a missing fix is
  /// not a zero coordinate.
  VehicleLocation? toLocation(
    String vehicleId, {
    required DateTime receivedAt,
    LocationSource source = LocationSource.snapshot,
  }) {
    final lat = latitude;
    final lon = longitude;
    if (lat == null || lon == null) {
      return null;
    }
    if (lat < -90 || lat > 90 || lon < -180 || lon > 180) {
      return null;
    }
    return VehicleLocation(
      vehicleId: vehicleId,
      latitude: lat,
      longitude: lon,
      receivedAt: receivedAt,
      recordedAt: recordedAt,
      speedKmh: speedKmh,
      headingDegrees: headingDegrees,
      ignition: ignition,
      satellites: satellites,
      gpsValid: gpsValid,
      odometerKm: odometerMeters == null ? null : odometerMeters! / 1000,
      batteryPercent: batteryPercent,
      gsmPercent: gsmPercent,
      externalVoltage: externalVoltage,
      statusRaw: status,
      source: source,
    );
  }
}
