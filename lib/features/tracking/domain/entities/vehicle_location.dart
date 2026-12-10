/// How a position reached the app.
enum LocationSource {
  /// Pushed by the realtime service on the open connection.
  live,

  /// Read over REST or embedded in a vehicle payload. A snapshot is never live, however recent it looks.
  snapshot,
}

/// Coarse tracking state reported by the gateway. The raw value is kept on the vehicle, so nothing is lost when
/// the backend adds a new one.
enum TrackingStatus {
  moving,
  stopped,
  idle,
  offline,
  alert,
  unknown;

  /// `MOVING`, `STOPPED`/`ONLINE`, `IDLE`, `OFFLINE`, `ALERT`. Anything else is [unknown].
  static TrackingStatus fromRaw(String? raw) => switch (raw?.toUpperCase()) {
    'MOVING' => moving,
    'STOPPED' || 'ONLINE' => stopped,
    'IDLE' => idle,
    'OFFLINE' => offline,
    'ALERT' => alert,
    _ => unknown,
  };
}

/// The last known position of a vehicle.
class VehicleLocation {
  const VehicleLocation({
    required this.vehicleId,
    required this.latitude,
    required this.longitude,
    required this.receivedAt,
    this.recordedAt,
    this.speedKmh,
    this.headingDegrees,
    this.ignition,
    this.satellites,
    this.gpsValid,
    this.odometerKm,
    this.batteryPercent,
    this.gsmPercent,
    this.externalVoltage,
    this.statusRaw,
    this.source = LocationSource.snapshot,
  });

  final String vehicleId;
  final double latitude;
  final double longitude;

  /// When this app received the position. Freshness is judged on this value, because device clocks drift.
  final DateTime receivedAt;

  /// When the device recorded the position, if the server said so.
  final DateTime? recordedAt;
  final double? speedKmh;
  final double? headingDegrees;
  final bool? ignition;

  /// Satellites in view and whether the fix is valid (`GET /tracking-service/tracking/vehicle/{id}`). Null when the
  /// source does not say; the app shows GPS quality only from these.
  final int? satellites;
  final bool? gpsValid;
  final double? odometerKm;

  /// The tracker's backup battery and GSM signal (0..100) and the vehicle's supply voltage, when the device reports
  /// them (tracking service, 2026-11-27). Null: not shown.
  final int? batteryPercent;
  final int? gsmPercent;
  final double? externalVoltage;

  /// The movement status the source sent with the position (`MOVING`, `STOPPED`), if any.
  final String? statusRaw;
  final LocationSource source;

  /// The time to show to the user: when the device recorded the position, or else when it arrived.
  DateTime get lastUpdatedAt => recordedAt ?? receivedAt;

  /// True only for a realtime position received within [window] of [now]. Everything else is last known.
  bool isLiveAt(DateTime now, Duration window) {
    return source == LocationSource.live &&
        now.difference(receivedAt) <= window;
  }

  VehicleLocation copyWith({DateTime? receivedAt, LocationSource? source}) {
    return VehicleLocation(
      vehicleId: vehicleId,
      latitude: latitude,
      longitude: longitude,
      receivedAt: receivedAt ?? this.receivedAt,
      recordedAt: recordedAt,
      speedKmh: speedKmh,
      headingDegrees: headingDegrees,
      ignition: ignition,
      satellites: satellites,
      gpsValid: gpsValid,
      odometerKm: odometerKm,
      batteryPercent: batteryPercent,
      gsmPercent: gsmPercent,
      externalVoltage: externalVoltage,
      statusRaw: statusRaw,
      source: source ?? this.source,
    );
  }
}
