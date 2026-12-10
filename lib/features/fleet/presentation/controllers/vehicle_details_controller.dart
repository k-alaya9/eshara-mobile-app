import 'dart:async';

import 'package:get/get.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/state/view_status.dart';
import '../../../incidents/domain/entities/incident.dart';
import '../../../incidents/domain/repositories/incident_repository.dart';
import '../../../theft/domain/theft.dart';
import '../../../tracking/domain/entities/vehicle_location.dart';
import '../../../tracking/domain/repositories/tracking_repository.dart';
import '../../domain/entities/vehicle.dart';
import '../../domain/repositories/vehicle_repository.dart';

/// One vehicle: details, driver, status and the position the map and the header show.
///
/// Live positions come from the realtime link while the screen is open. [dispose] cancels that subscription, so
/// no socket listener outlives the screen.
class VehicleDetailsController extends GetxController {
  VehicleDetailsController({
    VehicleRepository? repository,
    TrackingRepository? tracking,
    IncidentRepository? incidents,
  }) : _injectedVehicles = repository,
       _injectedTracking = tracking,
       _injectedIncidents = incidents;

  final VehicleRepository? _injectedVehicles;
  final TrackingRepository? _injectedTracking;
  final IncidentRepository? _injectedIncidents;

  IncidentRepository? get _incidents =>
      _injectedIncidents ??
      (Get.isRegistered<IncidentRepository>()
          ? Get.find<IncidentRepository>()
          : null);

  static const _closedIncidents = {
    IncidentStatus.resolved,
    IncidentStatus.closed,
    IncidentStatus.falsePositive,
  };

  VehicleRepository get _vehicles =>
      _injectedVehicles ?? Get.find<VehicleRepository>();
  TrackingRepository get _tracking =>
      _injectedTracking ?? Get.find<TrackingRepository>();

  final status = ViewStatus.idle.obs;
  final vehicle = Rxn<Vehicle>();
  final driver = Rxn<DriverAssignment>();
  final driverHistory = <DriverAssignment>[].obs;
  final failure = Rxn<AppFailure>();

  /// The newest position from the live link, if one arrived after the screen opened.
  final livePosition = Rxn<VehicleLocation>();

  /// The tracking service's latest fix: GPS satellites and validity, ignition, odometer (M10 readings).
  final latestFix = Rxn<VehicleLocation>();

  /// The newest incident on this vehicle that is not resolved, closed or a false alarm.
  final openIncident = Rxn<Incident>();

  /// Theft mode of the vehicle and what the server allows this user (M10 sensitive actions).
  final theft = Rxn<TheftState>();

  /// The position to show: the newest live one, else the position from the vehicle record.
  VehicleLocation? get position =>
      livePosition.value ?? vehicle.value?.lastLocation;

  /// True only when the position to show came from the live link within [liveWindow]. A stale value is never live.
  bool isLive(DateTime now, Duration liveWindow) =>
      position?.isLiveAt(now, liveWindow) ?? false;

  /// Set while a location refresh (REST) is in flight.
  final refreshingLocation = false.obs;

  String? _vehicleId;
  StreamSubscription<VehicleLocation>? _liveSubscription;

  String? get vehicleId => _vehicleId;

  @override
  void onInit() {
    super.onInit();
    // Opened by route: the argument is the vehicle id.
    final id = Get.arguments;
    if (id is String && id.isNotEmpty) {
      unawaited(loadVehicleDetails(id));
    }
  }

  /// Loads the vehicle and its driver, and starts receiving its live positions.
  Future<void> loadVehicleDetails(String id) async {
    if (_vehicleId != id) {
      await _stopLive();
    }
    _vehicleId = id;
    status.value = ViewStatus.loading;
    failure.value = null;
    try {
      final loaded = await _vehicles.getVehicle(id);
      final currentDriver = await _vehicles.getCurrentDriver(id);
      vehicle.value = loaded;
      driver.value = currentDriver;
      status.value = ViewStatus.success;
      _startLive(id);
      unawaited(_loadExtras(id));
    } on AppFailure catch (error) {
      failure.value = error;
      status.value = ViewStatus.error;
    }
  }

  /// Readings and the open incident: each is optional, so a refusal or a missing route leaves its card out.
  Future<void> loadTheft() async {
    final id = _vehicleId;
    if (id == null || !Get.isRegistered<TheftRepository>()) {
      return;
    }
    try {
      theft.value = await Get.find<TheftRepository>().state(id);
    } on AppFailure {
      // Without the theft permissions the section stays hidden.
      theft.value = null;
    }
  }

  Future<void> _loadExtras(String id) async {
    unawaited(loadTheft());
    try {
      latestFix.value = await _tracking.latestLocation(id);
    } on AppFailure {
      // The tracking route may be missing on a deployment (404 is already «no fix»); the vehicle record still shows.
    }
    try {
      final incidents = _incidents;
      if (incidents == null) {
        return;
      }
      final page = await incidents.listIncidents(
        IncidentQuery(vehicleId: id, size: 10),
      );
      openIncident.value = page.items
          .where((incident) => !_closedIncidents.contains(incident.status))
          .firstOrNull;
    } on AppFailure {
      // Without INCIDENT_READ the card says nothing rather than something wrong.
      openIncident.value = null;
    }
  }

  /// Pulls the latest position over REST, for when the live link is down or the screen needs a fresh fix.
  /// A REST position is a snapshot, so it is never presented as live.
  Future<void> refreshVehicleLocation() async {
    final id = _vehicleId;
    if (id == null || refreshingLocation.value) {
      return;
    }
    refreshingLocation.value = true;
    try {
      final latest = await _tracking.latestLocation(id);
      if (latest != null) {
        final current = livePosition.value;
        if (current == null ||
            latest.lastUpdatedAt.isAfter(current.lastUpdatedAt)) {
          livePosition.value = latest;
        }
      }
    } on AppFailure catch (error) {
      failure.value = error;
    } finally {
      refreshingLocation.value = false;
    }
  }

  /// Re-reads the vehicle's lifecycle and tracking state.
  Future<void> refreshVehicleStatus() async {
    final id = _vehicleId;
    final current = vehicle.value;
    if (id == null || current == null) {
      return;
    }
    try {
      final snapshot = await _vehicles.getVehicleStatus(id);
      vehicle.value = Vehicle(
        id: current.id,
        plate: current.plate,
        name: current.name,
        lifecycle: snapshot.lifecycle,
        lifecycleRaw: snapshot.lifecycleRaw,
        trackingStatus: snapshot.trackingStatus,
        trackingStatusRaw: snapshot.trackingStatusRaw,
        vin: current.vin,
        color: current.color,
        vehicleType: current.vehicleType,
        imageUrl: current.imageUrl,
        fuelType: current.fuelType,
        manufactureYear: current.manufactureYear,
        odometerKm: current.odometerKm,
        speedLimitKmh: current.speedLimitKmh,
        companyId: current.companyId,
        branchId: current.branchId,
        fleetId: current.fleetId,
        groupId: current.groupId,
        lastLocation: snapshot.lastLocation ?? current.lastLocation,
        updatedAt: current.updatedAt,
        version: current.version,
        driverId: current.driverId,
        driverName: current.driverName,
        fleetName: current.fleetName,
        groupName: current.groupName,
        deviceId: current.deviceId,
      );
    } on AppFailure catch (error) {
      failure.value = error;
    }
  }

  Future<void> loadDriverHistory({int page = 0, int size = 20}) async {
    final id = _vehicleId;
    if (id == null) {
      return;
    }
    try {
      final result = await _vehicles.getDriverHistory(
        id,
        page: page,
        size: size,
      );
      driverHistory.assignAll(result.items);
    } on AppFailure catch (error) {
      failure.value = error;
    }
  }

  void _startLive(String id) {
    unawaited(_stopLive());
    _liveSubscription = _tracking
        .liveLocations(id)
        .listen(
          (position) => livePosition.value = position,
          onError: (Object error) {
            if (error is AppFailure) {
              failure.value = error;
            }
          },
        );
  }

  Future<void> _stopLive() async {
    final subscription = _liveSubscription;
    _liveSubscription = null;
    await subscription?.cancel();
  }

  @override
  void onClose() {
    unawaited(_stopLive());
    super.onClose();
  }
}
