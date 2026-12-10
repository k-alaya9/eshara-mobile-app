import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/core/network/json_reader.dart';
import 'package:fleet_platform_mobile/features/fleet/domain/entities/vehicle.dart';
import 'package:fleet_platform_mobile/features/fleet/domain/repositories/vehicle_repository.dart';
import 'package:fleet_platform_mobile/features/tracking/domain/entities/vehicle_location.dart';
import 'package:fleet_platform_mobile/features/tracking/domain/repositories/tracking_repository.dart';
import 'package:fleet_platform_mobile/core/realtime/realtime_client.dart';

/// A [VehicleRepository] over a scripted list. Nothing leaves the process.
class FakeVehicleRepository implements VehicleRepository {
  FakeVehicleRepository([List<Vehicle>? vehicles])
    : vehicles = vehicles ?? demoFleet();

  List<Vehicle> vehicles;
  AppFailure? failure;
  int searches = 0;

  @override
  Future<PageResult<Vehicle>> searchVehicles(VehicleQuery query) async {
    searches++;
    final error = failure;
    if (error != null) {
      throw error;
    }
    final start = query.page * query.size;
    final items = vehicles.skip(start).take(query.size).toList();
    return PageResult<Vehicle>(
      items: items,
      page: query.page,
      size: query.size,
      totalElements: vehicles.length,
      totalPages: (vehicles.length / query.size).ceil(),
    );
  }

  @override
  Future<Vehicle> getVehicle(String id) async {
    final error = failure;
    if (error != null) {
      throw error;
    }
    return vehicles.firstWhere((v) => v.id == id);
  }

  @override
  Future<VehicleStatusSnapshot> getVehicleStatus(String id) async {
    final vehicle = await getVehicle(id);
    return VehicleStatusSnapshot(
      lifecycle: vehicle.lifecycle,
      trackingStatus: vehicle.trackingStatus,
      lastLocation: vehicle.lastLocation,
    );
  }

  @override
  Future<DriverAssignment?> getCurrentDriver(String id) async {
    final vehicle = await getVehicle(id);
    final driverId = vehicle.driverId;
    return driverId == null
        ? null
        : DriverAssignment(driverId: driverId, driverName: vehicle.driverName);
  }

  @override
  Future<PageResult<DriverAssignment>> getDriverHistory(
    String id, {
    int page = 0,
    int size = 20,
  }) async => const PageResult(
    items: [],
    page: 0,
    size: 0,
    totalElements: 0,
    totalPages: 0,
  );
}

/// A [TrackingRepository] with a scripted latest fix and no live link.
class FakeTrackingRepository implements TrackingRepository {
  VehicleLocation? latest;

  @override
  Future<VehicleLocation?> latestLocation(String vehicleId) async => latest;

  @override
  Future<void> watchVehicles(Iterable<String> vehicleIds) async {}

  @override
  void unwatchVehicles(Iterable<String> vehicleIds) {}

  @override
  Stream<VehicleLocation> liveLocations(String vehicleId) =>
      const Stream.empty();

  @override
  Stream<RealtimeState> get connectionStates => const Stream.empty();

  @override
  RealtimeState get connectionState => RealtimeState.idle;

  @override
  Future<void> stopRealtime() async {}
}

Vehicle demoVehicle({
  required String id,
  required String plate,
  String? name,
  String tracking = 'MOVING',
  String lifecycle = 'ACTIVE',
  String? driver,
  double speed = 40,
  Duration age = const Duration(seconds: 9),
  bool ignition = true,
  String? deviceId,
  double latitude = 33.51,
  double longitude = 36.29,
  String groupId = 'g-1',
  String groupName = 'التوزيع',
  String? fleetName,
}) {
  final now = DateTime.now().toUtc();
  return Vehicle(
    id: id,
    plate: plate,
    name: name,
    companyId: '7',
    groupId: groupId,
    lifecycle: VehicleLifecycle.fromRaw(lifecycle),
    lifecycleRaw: lifecycle,
    trackingStatus: TrackingStatus.fromRaw(tracking),
    trackingStatusRaw: tracking,
    driverId: driver == null ? null : 'd-$id',
    driverName: driver,
    groupName: groupName,
    fleetName: fleetName,
    deviceId: deviceId,
    odometerKm: 86410,
    lastLocation: VehicleLocation(
      vehicleId: id,
      latitude: latitude,
      longitude: longitude,
      receivedAt: now,
      recordedAt: now.subtract(age),
      speedKmh: speed,
      headingDegrees: 120,
      ignition: ignition,
    ),
  );
}

/// The vehicles of the M09 design.
List<Vehicle> demoFleet() => [
  demoVehicle(
    id: '1',
    plate: '668-2093',
    name: 'فان 09',
    driver: 'نور الدين',
    speed: 54,
    deviceId: '356307042443809',
  ),
  demoVehicle(
    id: '2',
    plate: '145-8890',
    name: 'شاحنة 11',
    lifecycle: 'STOLEN',
    speed: 71,
    age: const Duration(seconds: 3),
    latitude: 33.52,
  ),
  demoVehicle(
    id: '3',
    plate: '612-4471',
    name: 'فان 02',
    tracking: 'IDLE',
    driver: 'كريم حداد',
    speed: 0,
    age: const Duration(minutes: 1),
    latitude: 33.50,
  ),
  demoVehicle(
    id: '4',
    plate: '331-7702',
    name: 'شاحنة 08',
    tracking: 'STOPPED',
    driver: 'فادي نصر',
    speed: 0,
    age: const Duration(minutes: 47),
    ignition: false,
    latitude: 33.49,
  ),
  demoVehicle(
    id: '5',
    plate: '903-1187',
    name: 'شاحنة 04',
    tracking: 'STOPPED',
    driver: 'حسام يوسف',
    speed: 0,
    age: const Duration(minutes: 3),
    latitude: 33.53,
  ),
];
