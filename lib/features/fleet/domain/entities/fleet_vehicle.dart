import '../../../../core/config/app_config.dart';
import '../../../../core/realtime/realtime_frame.dart';
import 'vehicle.dart';

/// The six live states a vehicle is shown in (home cards, map chips, list badges). Each vehicle is in exactly one.
enum VehicleLiveStatus {
  moving,
  stopped,
  idle,
  offline,
  alert,
  stolen;

  /// The backend's status keys (`vehiclesByStatus`, `tracking.status`). `ONLINE` without movement counts as stopped
  /// and an unknown value as offline, as on the web.
  static VehicleLiveStatus fromRaw(String raw) => switch (raw.toUpperCase()) {
    'MOVING' => moving,
    'STOPPED' || 'ONLINE' => stopped,
    'IDLE' => idle,
    'ALERT' => alert,
    'STOLEN' => stolen,
    _ => offline,
  };

  /// Display priority when several apply (M07 rule 4): stolen > alert > offline > idle > moving > stopped.
  int get priority => switch (this) {
    stolen => 0,
    alert => 1,
    offline => 2,
    idle => 3,
    moving => 4,
    stopped => 5,
  };
}

/// One vehicle of the company as the map and the list show it: the vehicle record plus its newest position. Plain
/// values only, so it can be cached and shown offline with its time.
class FleetVehicle {
  const FleetVehicle({
    required this.id,
    required this.plate,
    this.name,
    this.driverId,
    this.driverName,
    this.groupName,
    this.fleetName,
    this.lifecycleRaw,
    this.trackingRaw,
    this.latitude,
    this.longitude,
    this.speedKmh,
    this.heading,
    this.ignition,
    this.lastFixAt,
    this.deviceId,
    this.odometerKm,
    this.live = false,
  });

  factory FleetVehicle.fromVehicle(Vehicle vehicle) {
    final location = vehicle.lastLocation;
    return FleetVehicle(
      id: vehicle.id,
      plate: vehicle.plate,
      name: vehicle.name,
      driverId: vehicle.driverId,
      driverName: vehicle.driverName,
      groupName: vehicle.groupName,
      fleetName: vehicle.fleetName,
      lifecycleRaw: vehicle.lifecycleRaw,
      trackingRaw: vehicle.trackingStatusRaw,
      latitude: location?.latitude,
      longitude: location?.longitude,
      speedKmh: location?.speedKmh,
      heading: location?.headingDegrees,
      ignition: location?.ignition,
      lastFixAt: location?.recordedAt,
      deviceId: vehicle.deviceId,
      odometerKm: vehicle.odometerKm,
    );
  }

  factory FleetVehicle.fromJson(Map<String, dynamic> json) {
    return FleetVehicle(
      id: json['id'] as String,
      plate: json['plate'] as String? ?? '',
      name: json['name'] as String?,
      driverId: json['driverId'] as String?,
      driverName: json['driverName'] as String?,
      groupName: json['groupName'] as String?,
      fleetName: json['fleetName'] as String?,
      lifecycleRaw: json['lifecycleRaw'] as String?,
      trackingRaw: json['trackingRaw'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      speedKmh: (json['speedKmh'] as num?)?.toDouble(),
      heading: (json['heading'] as num?)?.toDouble(),
      ignition: json['ignition'] as bool?,
      lastFixAt: json['lastFixAt'] is String
          ? DateTime.tryParse(json['lastFixAt'] as String)?.toUtc()
          : null,
      deviceId: json['deviceId'] as String?,
      odometerKm: (json['odometerKm'] as num?)?.toDouble(),
    );
  }

  final String id;
  final String plate;
  final String? name;
  final String? driverId;
  final String? driverName;
  final String? groupName;
  final String? fleetName;
  final String? lifecycleRaw;

  /// The tracking status as the server or the last live frame said it (`MOVING`, `STOPPED`, `IDLE`, …).
  final String? trackingRaw;
  final double? latitude;
  final double? longitude;
  final double? speedKmh;
  final double? heading;
  final bool? ignition;

  /// The GPS fix time of the newest position.
  final DateTime? lastFixAt;
  final String? deviceId;
  final double? odometerKm;

  /// The newest position came over the realtime link (not cached, not REST).
  final bool live;

  bool get hasPosition => latitude != null && longitude != null;

  /// The model when there is one, otherwise the plate.
  String get displayName =>
      name?.trim().isNotEmpty == true ? name!.trim() : plate;

  /// No fix for longer than the offline threshold (10 minutes, REALTIME_CONTRACT §5 and M09 rule 3).
  bool isStaleAt(DateTime now) {
    final at = lastFixAt;
    return at == null || now.difference(at) > AppConfig.realtimeStaleAfter;
  }

  /// The one state to show now: stolen and alert come from the server; without a fix for 10 minutes it is offline;
  /// otherwise the newest status the server or the live link gave.
  VehicleLiveStatus statusAt(DateTime now) {
    if (lifecycleRaw?.toUpperCase() == 'STOLEN') {
      return VehicleLiveStatus.stolen;
    }
    final base = VehicleLiveStatus.fromRaw(trackingRaw ?? '');
    if (base == VehicleLiveStatus.alert) {
      return VehicleLiveStatus.alert;
    }
    if (isStaleAt(now)) {
      return VehicleLiveStatus.offline;
    }
    return base;
  }

  /// This vehicle with a live position applied. A fix older than the one held is ignored (M08 rule 2), so a late
  /// frame never moves the marker backwards.
  FleetVehicle withFrame(VehicleLocationFrame frame) {
    final held = lastFixAt;
    final at = frame.recordedAt;
    if (held != null && at != null && at.isBefore(held)) {
      return this;
    }
    final keepAlert = trackingRaw?.toUpperCase() == 'ALERT';
    return FleetVehicle(
      id: id,
      plate: plate,
      name: name,
      driverId: driverId,
      driverName: driverName,
      groupName: groupName,
      fleetName: fleetName,
      lifecycleRaw: lifecycleRaw,
      trackingRaw: keepAlert ? trackingRaw : (frame.status ?? trackingRaw),
      latitude: frame.latitude,
      longitude: frame.longitude,
      speedKmh: frame.speedKmh ?? speedKmh,
      heading: frame.heading ?? heading,
      ignition: frame.ignition ?? ignition,
      lastFixAt: at ?? DateTime.now().toUtc(),
      deviceId: deviceId,
      odometerKm: odometerKm,
      live: true,
    );
  }

  /// Search by plate or name, ignoring case, spaces and dashes, hamza forms and Arabic / Latin digits (M09).
  bool matches(String query) {
    final needle = normalizeSearch(query);
    if (needle.isEmpty) {
      return true;
    }
    return normalizeSearch(plate).contains(needle) ||
        normalizeSearch(name ?? '').contains(needle) ||
        normalizeSearch(driverName ?? '').contains(needle);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'plate': plate,
    'name': name,
    'driverId': driverId,
    'driverName': driverName,
    'groupName': groupName,
    'fleetName': fleetName,
    'lifecycleRaw': lifecycleRaw,
    'trackingRaw': trackingRaw,
    'latitude': latitude,
    'longitude': longitude,
    'speedKmh': speedKmh,
    'heading': heading,
    'ignition': ignition,
    'lastFixAt': lastFixAt?.toIso8601String(),
    'deviceId': deviceId,
    'odometerKm': odometerKm,
  };
}

const _arabicDigits = '٠١٢٣٤٥٦٧٨٩';
const _persianDigits = '۰۱۲۳۴۵۶۷۸۹';

/// Lower case, Latin digits, one alef for every hamza form, ta marbuta as ha, alef maqsura as ya, and no spaces,
/// dashes or dots.
String normalizeSearch(String value) {
  final buffer = StringBuffer();
  for (final rune in value.toLowerCase().runes) {
    final char = String.fromCharCode(rune);
    final arabic = _arabicDigits.indexOf(char);
    final persian = _persianDigits.indexOf(char);
    if (arabic >= 0) {
      buffer.write(arabic);
    } else if (persian >= 0) {
      buffer.write(persian);
    } else if ('أإآٱ'.contains(char)) {
      buffer.write('ا');
    } else if (char == 'ة') {
      buffer.write('ه');
    } else if (char == 'ى') {
      buffer.write('ي');
    } else if (char == 'ؤ') {
      buffer.write('و');
    } else if (char == 'ئ') {
      buffer.write('ي');
    } else if (' -_.·ـ'.contains(char)) {
      continue;
    } else {
      buffer.write(char);
    }
  }
  return buffer.toString();
}
