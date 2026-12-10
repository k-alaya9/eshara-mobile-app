import '../../../tracking/domain/entities/vehicle_location.dart';

/// Lifecycle of a vehicle in the company's fleet. Unknown raw values map to [unknown]; the raw value is kept on
/// [Vehicle.lifecycleRaw].
enum VehicleLifecycle {
  active,
  maintenance,
  outOfService,
  stolen,
  sold,
  unknown;

  static VehicleLifecycle fromRaw(String? raw) => switch (raw?.toUpperCase()) {
    'ACTIVE' => active,
    'MAINTENANCE' => maintenance,
    'OUT_OF_SERVICE' => outOfService,
    'STOLEN' => stolen,
    'SOLD' => sold,
    _ => unknown,
  };
}

/// A vehicle as the signed-in user may see it. Fields the gateway did not send are null. Nothing is invented.
class Vehicle {
  const Vehicle({
    required this.id,
    required this.plate,
    required this.lifecycle,
    required this.trackingStatus,
    this.lifecycleRaw,
    this.trackingStatusRaw,
    this.name,
    this.vin,
    this.color,
    this.vehicleType,
    this.imageUrl,
    this.fuelType,
    this.manufactureYear,
    this.odometerKm,
    this.speedLimitKmh,
    this.companyId,
    this.branchId,
    this.fleetId,
    this.groupId,
    this.lastLocation,
    this.updatedAt,
    this.version,
    this.driverId,
    this.driverName,
    this.fleetName,
    this.groupName,
    this.deviceId,
  });

  final String id;
  final String plate;
  final String? name;
  final VehicleLifecycle lifecycle;
  final String? lifecycleRaw;
  final TrackingStatus trackingStatus;
  final String? trackingStatusRaw;
  final String? vin;
  final String? color;
  final String? vehicleType;
  final String? imageUrl;
  final String? fuelType;
  final int? manufactureYear;
  final double? odometerKm;
  final double? speedLimitKmh;
  final String? companyId;
  final String? branchId;
  final String? fleetId;
  final String? groupId;

  /// The last known position. Check [VehicleLocation.source] before showing it as live.
  final VehicleLocation? lastLocation;
  final DateTime? updatedAt;

  /// Optimistic-concurrency version the gateway returns with the vehicle.
  final int? version;

  /// The current driver (`currentDriver {id, name}`). Null when none is assigned.
  final String? driverId;
  final String? driverName;
  final String? fleetName;
  final String? groupName;

  /// The device's IMEI (`currentDeviceId`). Never shown in full on the phone.
  final String? deviceId;

  /// The name to show: the model when there is one, otherwise the plate.
  String get displayName =>
      name?.trim().isNotEmpty == true ? name!.trim() : plate;
}

/// The current or a past driver of a vehicle.
class DriverAssignment {
  const DriverAssignment({
    required this.driverId,
    this.driverName,
    this.assignedFrom,
    this.notes,
  });

  final String driverId;
  final String? driverName;
  final DateTime? assignedFrom;
  final String? notes;
}

/// The vehicle's status endpoint: the lifecycle and the tracking state, with the last position when there is one.
class VehicleStatusSnapshot {
  const VehicleStatusSnapshot({
    required this.lifecycle,
    required this.trackingStatus,
    this.lifecycleRaw,
    this.trackingStatusRaw,
    this.lastLocation,
  });

  final VehicleLifecycle lifecycle;
  final String? lifecycleRaw;
  final TrackingStatus trackingStatus;
  final String? trackingStatusRaw;
  final VehicleLocation? lastLocation;
}

/// Sort orders the gateway accepts for the vehicle list.
enum VehicleSort {
  plateAsc('plateNumber,asc'),
  plateDesc('plateNumber,desc'),
  nameAsc('vehicleModel,asc'),
  nameDesc('vehicleModel,desc'),
  updatedDesc('updatedAt,desc');

  const VehicleSort(this.gatewayValue);

  final String gatewayValue;
}

/// The filters and paging of the vehicle list. [page] is zero-based, as the gateway counts pages.
class VehicleQuery {
  const VehicleQuery({
    this.text,
    this.customerId,
    this.branchId,
    this.groupId,
    this.fleetId,
    this.driverId,
    this.lifecycleStatus,
    this.trackingStatus,
    this.sort = VehicleSort.plateAsc,
    this.page = 0,
    this.size = 20,
  });

  /// Matched against the plate number first, then the VIN.
  final String? text;
  final String? customerId;
  final String? branchId;
  final String? groupId;
  final String? fleetId;
  final String? driverId;

  /// The backend's lifecycle value (`ACTIVE`, `MAINTENANCE`, …).
  final String? lifecycleStatus;

  /// The backend's tracking value (`MOVING`, `STOPPED`, …).
  final String? trackingStatus;
  final VehicleSort sort;
  final int page;
  final int size;

  VehicleQuery copyWith({
    String? text,
    String? customerId,
    String? branchId,
    String? groupId,
    String? fleetId,
    String? driverId,
    String? lifecycleStatus,
    String? trackingStatus,
    VehicleSort? sort,
    int? page,
    int? size,
  }) {
    return VehicleQuery(
      text: text ?? this.text,
      customerId: customerId ?? this.customerId,
      branchId: branchId ?? this.branchId,
      groupId: groupId ?? this.groupId,
      fleetId: fleetId ?? this.fleetId,
      driverId: driverId ?? this.driverId,
      lifecycleStatus: lifecycleStatus ?? this.lifecycleStatus,
      trackingStatus: trackingStatus ?? this.trackingStatus,
      sort: sort ?? this.sort,
      page: page ?? this.page,
      size: size ?? this.size,
    );
  }
}
