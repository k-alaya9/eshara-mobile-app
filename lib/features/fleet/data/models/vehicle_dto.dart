import '../../../../core/errors/app_failure.dart';
import '../../../../core/network/json_reader.dart';
import '../../../tracking/data/models/location_dto.dart';
import '../../../tracking/domain/entities/vehicle_location.dart';
import '../../domain/entities/vehicle.dart';

/// `GET /fleet-service/api/v1/vehicles/{id}` and each item of the vehicle list.
class VehicleDto {
  const VehicleDto({
    required this.id,
    required this.plate,
    this.name,
    this.lifecycleStatus,
    this.trackingStatus,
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
    this.tracking,
    this.updatedAt,
    this.version,
    this.driverId,
    this.driverName,
    this.fleetName,
    this.groupName,
    this.deviceId,
  });

  factory VehicleDto.fromJson(JsonMap json) {
    const context = 'vehicle';
    final id = JsonReader.string(json, 'id');
    if (id == null) {
      throw AppFailure.malformed(context);
    }
    final trackingJson = JsonReader.optionalObject(json, 'tracking');
    final driver = JsonReader.optionalObject(json, 'currentDriver');
    final fleet = JsonReader.optionalObject(json, 'fleet');
    final group = JsonReader.optionalObject(json, 'group');
    return VehicleDto(
      id: id,
      plate: JsonReader.firstString(json, const ['plateNumber', 'plate']) ?? '',
      name: JsonReader.firstString(json, const ['vehicleModel', 'name']),
      lifecycleStatus: JsonReader.string(json, 'lifecycleStatus'),
      trackingStatus:
          JsonReader.string(json, 'trackingStatus') ??
          (trackingJson == null
              ? null
              : JsonReader.string(trackingJson, 'status')),
      vin: JsonReader.string(json, 'vin'),
      color: JsonReader.string(json, 'color'),
      vehicleType: JsonReader.string(json, 'vehicleType'),
      imageUrl: JsonReader.string(json, 'imageUrl'),
      fuelType: JsonReader.string(json, 'fuelType'),
      manufactureYear: JsonReader.integer(json, 'manufactureYear'),
      odometerKm: JsonReader.number(json, 'odometerKm'),
      speedLimitKmh: JsonReader.number(json, 'speedLimitKmh'),
      companyId: JsonReader.string(json, 'companyId'),
      branchId: JsonReader.string(json, 'branchId'),
      fleetId:
          JsonReader.string(json, 'fleetId') ??
          (fleet == null ? null : JsonReader.string(fleet, 'id')),
      groupId:
          JsonReader.string(json, 'groupId') ??
          (group == null ? null : JsonReader.string(group, 'id')),
      driverId: driver == null ? null : JsonReader.string(driver, 'id'),
      driverName: driver == null ? null : JsonReader.string(driver, 'name'),
      fleetName: fleet == null ? null : JsonReader.string(fleet, 'name'),
      groupName: group == null ? null : JsonReader.string(group, 'name'),
      deviceId: JsonReader.string(json, 'currentDeviceId'),
      tracking: trackingJson == null
          ? null
          : TrackingDto.fromJson(trackingJson),
      updatedAt: JsonReader.dateTime(json, 'updatedAt'),
      version: JsonReader.integer(json, 'version'),
    );
  }

  final String id;
  final String plate;
  final String? name;
  final String? lifecycleStatus;
  final String? trackingStatus;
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
  final TrackingDto? tracking;
  final DateTime? updatedAt;
  final int? version;
  final String? driverId;
  final String? driverName;
  final String? fleetName;
  final String? groupName;
  final String? deviceId;

  Vehicle toEntity({DateTime? receivedAt}) {
    final now = receivedAt ?? DateTime.now().toUtc();
    final location = tracking?.toLocation(id, receivedAt: now);
    return Vehicle(
      id: id,
      plate: plate,
      name: name,
      lifecycle: VehicleLifecycle.fromRaw(lifecycleStatus),
      lifecycleRaw: lifecycleStatus,
      trackingStatus: TrackingStatus.fromRaw(
        trackingStatus ?? tracking?.status,
      ),
      trackingStatusRaw: trackingStatus ?? tracking?.status,
      vin: vin,
      color: color,
      vehicleType: vehicleType,
      imageUrl: imageUrl,
      fuelType: fuelType,
      manufactureYear: manufactureYear,
      odometerKm: odometerKm,
      speedLimitKmh: speedLimitKmh,
      companyId: companyId,
      branchId: branchId,
      fleetId: fleetId,
      groupId: groupId,
      lastLocation: location,
      updatedAt: updatedAt,
      version: version,
      driverId: driverId,
      driverName: driverName,
      fleetName: fleetName,
      groupName: groupName,
      deviceId: deviceId,
    );
  }
}

/// `GET /fleet-service/api/v1/vehicles/{id}/status`.
class VehicleStatusDto {
  const VehicleStatusDto({
    this.lifecycleStatus,
    this.trackingStatus,
    this.tracking,
  });

  factory VehicleStatusDto.fromJson(JsonMap json) {
    final trackingJson = JsonReader.optionalObject(json, 'tracking') ?? json;
    return VehicleStatusDto(
      lifecycleStatus: JsonReader.string(json, 'lifecycleStatus'),
      trackingStatus:
          JsonReader.string(json, 'trackingStatus') ??
          JsonReader.string(trackingJson, 'status'),
      tracking: TrackingDto.fromJson(trackingJson),
    );
  }

  final String? lifecycleStatus;
  final String? trackingStatus;
  final TrackingDto? tracking;

  VehicleStatusSnapshot toEntity(
    String vehicleId, {
    required DateTime receivedAt,
  }) {
    return VehicleStatusSnapshot(
      lifecycle: VehicleLifecycle.fromRaw(lifecycleStatus),
      lifecycleRaw: lifecycleStatus,
      trackingStatus: TrackingStatus.fromRaw(
        trackingStatus ?? tracking?.status,
      ),
      trackingStatusRaw: trackingStatus ?? tracking?.status,
      lastLocation: tracking?.toLocation(vehicleId, receivedAt: receivedAt),
    );
  }
}

/// `GET /fleet-service/api/v1/vehicles/{id}/driver` and each item of the driver history.
class DriverAssignmentDto {
  const DriverAssignmentDto({
    required this.driverId,
    this.driverName,
    this.assignedFrom,
    this.notes,
  });

  factory DriverAssignmentDto.fromJson(JsonMap json) {
    final driverId = JsonReader.firstString(json, const ['driverId', 'id']);
    if (driverId == null) {
      throw AppFailure.malformed('driver assignment');
    }
    return DriverAssignmentDto(
      driverId: driverId,
      driverName: JsonReader.firstString(json, const [
        'driverName',
        'fullName',
        'name',
      ]),
      assignedFrom:
          JsonReader.dateTime(json, 'assignedFrom') ??
          JsonReader.dateTime(json, 'createdAt'),
      notes: JsonReader.string(json, 'notes'),
    );
  }

  final String driverId;
  final String? driverName;
  final DateTime? assignedFrom;
  final String? notes;

  DriverAssignment toEntity() => DriverAssignment(
    driverId: driverId,
    driverName: driverName,
    assignedFrom: assignedFrom,
    notes: notes,
  );
}
