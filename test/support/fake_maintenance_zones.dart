import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/core/network/json_reader.dart';
import 'package:fleet_platform_mobile/features/geofences/domain/entities/geofence.dart';
import 'package:fleet_platform_mobile/features/geofences/domain/repositories/geofence_repository.dart';
import 'package:fleet_platform_mobile/features/maintenance/domain/maintenance.dart';

/// A [MaintenanceRepository] over scripted plans per vehicle id. A vehicle in [failing] fails its read.
class FakeMaintenanceRepository implements MaintenanceRepository {
  FakeMaintenanceRepository({
    Map<String, List<MaintenanceCard Function(MaintenanceVehicleRef)>>? plans,
  }) : plans = plans ?? demoPlans();

  Map<String, List<MaintenanceCard Function(MaintenanceVehicleRef)>> plans;
  final Set<String> failing = {};
  List<ExpiringItem> vehicleDocuments = demoVehicleDocuments();
  List<ExpiringItem> licences = demoLicences();
  AppFailure failure = const AppFailure(
    kind: FailureKind.server,
    message: 'down',
    statusCode: 500,
  );
  int planReads = 0;

  @override
  Future<List<MaintenanceCard>> plansOf(MaintenanceVehicleRef vehicle) async {
    planReads++;
    if (failing.contains(vehicle.id)) {
      throw failure;
    }
    return [for (final make in plans[vehicle.id] ?? const []) make(vehicle)];
  }

  @override
  Future<List<ExpiringItem>> expiringVehicleDocuments({
    int withinDays = 30,
    int limit = 50,
  }) async => vehicleDocuments;

  @override
  Future<List<ExpiringItem>> expiringDriverLicences({
    required DateTime today,
    int withinDays = 30,
  }) async => licences;
}

MaintenanceCard Function(MaintenanceVehicleRef) plan({
  required String id,
  required String name,
  required String stage,
  double? remainingKm,
  int? remainingDays,
  double? nextDueKm,
  DateTime? nextDueDate,
  double? intervalKm,
  int? intervalDays,
}) =>
    (vehicle) => MaintenanceCard(
      vehicle: vehicle,
      planId: id,
      name: name,
      stage: MaintenanceStage.fromRaw(stage),
      remainingKm: remainingKm,
      remainingDays: remainingDays,
      nextDueKm: nextDueKm,
      nextDueDate: nextDueDate,
      intervalKm: intervalKm,
      intervalDays: intervalDays,
    );

/// The M21 design: two overdue, one due, one upcoming.
Map<String, List<MaintenanceCard Function(MaintenanceVehicleRef)>>
demoPlans() => {
  '5': [
    plan(
      id: 'p-oil',
      name: 'تغيير زيت وفلتر',
      stage: 'OVERDUE',
      remainingKm: -620,
      nextDueKm: 96000,
      intervalKm: 10000,
    ),
  ],
  '4': [
    plan(
      id: 'p-brakes',
      name: 'فحص فرامل',
      stage: 'OVERDUE',
      remainingDays: -9,
      nextDueDate: DateTime(2026, 9, 20),
      intervalDays: 90,
    ),
  ],
  '1': [
    plan(
      id: 'p-tires',
      name: 'تبديل إطارات',
      stage: 'DUE_SOON',
      remainingKm: 90,
      nextDueKm: 86500,
      intervalKm: 1500,
    ),
  ],
  '3': [
    plan(
      id: 'p-oil2',
      name: 'تغيير زيت',
      stage: 'OK',
      remainingKm: 1400,
      nextDueKm: 52000,
      intervalKm: 5000,
    ),
  ],
};

List<ExpiringItem> demoVehicleDocuments() => [
  ExpiringItem(
    kind: ExpiringKind.vehicleDocument,
    expiresAt: DateTime(2026, 11, 18),
    ownerId: '1',
    ownerName: '668-2093',
    documentType: 'INSURANCE',
    daysLeft: 7,
  ),
];

List<ExpiringItem> demoLicences() => [
  ExpiringItem(
    kind: ExpiringKind.driverLicence,
    expiresAt: DateTime(2026, 11, 26),
    ownerId: 'd-5',
    ownerName: 'حسام يوسف',
    daysLeft: 15,
  ),
];

/// A [GeofenceRepository] over scripted zones, assignments, rules and events.
class FakeGeofenceRepository implements GeofenceRepository {
  FakeGeofenceRepository() {
    reset();
  }

  late List<Geofence> zones;
  late Map<String, List<GeofenceAssignment>> assignments;
  late Map<String, List<GeofenceRule>> rules;
  late List<GeofenceEvent> events;
  AppFailure? listFailure;
  final Set<String> rulesForbidden = {};

  /// The M11 design around vehicle 1 (33.51, 36.29).
  void reset() {
    zones = const [
      Geofence(
        id: 'z1',
        name: 'المستودع الرئيسي',
        geometry: CircleGeometry(
          center: GeoPoint(latitude: 33.51, longitude: 36.29),
          radiusMeters: 800,
        ),
        status: GeofenceStatus.active,
        companyId: '7',
        category: 'WAREHOUSE',
        activeAssignmentCount: 1,
        activeRuleCount: 1,
      ),
      Geofence(
        id: 'z2',
        name: 'منطقة التوزيع — المزة',
        geometry: PolygonGeometry([
          GeoPoint(latitude: 33.50, longitude: 36.24),
          GeoPoint(latitude: 33.50, longitude: 36.26),
          GeoPoint(latitude: 33.52, longitude: 36.26),
          GeoPoint(latitude: 33.52, longitude: 36.24),
        ]),
        status: GeofenceStatus.active,
        companyId: '7',
        category: 'ALLOWED',
        activeAssignmentCount: 1,
        activeRuleCount: 2,
      ),
      Geofence(
        id: 'z3',
        name: 'منطقة ممنوعة — الطريق الدولي',
        geometry: PolygonGeometry([
          GeoPoint(latitude: 33.40, longitude: 36.10),
          GeoPoint(latitude: 33.40, longitude: 36.12),
          GeoPoint(latitude: 33.42, longitude: 36.12),
        ]),
        status: GeofenceStatus.active,
        companyId: '7',
        category: 'FORBIDDEN',
        activeAssignmentCount: 0,
        activeRuleCount: 0,
      ),
      Geofence(
        id: 'z4',
        name: 'منطقة مركبة تانية',
        geometry: CircleGeometry(
          center: GeoPoint(latitude: 33.60, longitude: 36.30),
          radiusMeters: 300,
        ),
        status: GeofenceStatus.active,
        companyId: '7',
        activeAssignmentCount: 1,
      ),
    ];
    assignments = {
      'z1': const [
        GeofenceAssignment(id: 'a1', assignmentType: 'VEHICLE', vehicleId: '1'),
      ],
      'z2': const [
        GeofenceAssignment(
          id: 'a2',
          assignmentType: 'VEHICLE_GROUP',
          vehicleGroupId: 'g-1',
        ),
      ],
      'z4': const [
        GeofenceAssignment(id: 'a4', assignmentType: 'VEHICLE', vehicleId: '9'),
      ],
    };
    rules = {
      'z1': const [
        GeofenceRule(
          id: 'r1',
          name: 'exit',
          eventType: GeofenceEventType.exited,
          statusRaw: 'ACTIVE',
        ),
      ],
      'z2': const [
        GeofenceRule(
          id: 'r2',
          name: 'enter',
          eventType: GeofenceEventType.entered,
          statusRaw: 'ACTIVE',
          schedules: [
            GeofenceRuleSchedule(
              daysOfWeek: ['MONDAY'],
              startTime: '08:00',
              endTime: '17:00',
            ),
          ],
        ),
        GeofenceRule(
          id: 'r3',
          name: 'exit',
          eventType: GeofenceEventType.exited,
          statusRaw: 'ACTIVE',
        ),
      ],
    };
    final now = DateTime.now().toUtc();
    events = [
      GeofenceEvent(
        id: 'e1',
        eventType: GeofenceEventType.entered,
        geofenceId: 'z1',
        vehicleId: '1',
        occurredAt: now.subtract(const Duration(hours: 1)),
      ),
      GeofenceEvent(
        id: 'e2',
        eventType: GeofenceEventType.exited,
        geofenceId: 'z2',
        vehicleId: '1',
        occurredAt: now.subtract(const Duration(hours: 2)),
      ),
      GeofenceEvent(
        id: 'e3',
        eventType: GeofenceEventType.entered,
        geofenceId: 'z2',
        vehicleId: '1',
        occurredAt: now.subtract(const Duration(hours: 3)),
      ),
      GeofenceEvent(
        id: 'old',
        eventType: GeofenceEventType.entered,
        geofenceId: 'z2',
        vehicleId: '1',
        occurredAt: now.subtract(const Duration(days: 9)),
      ),
    ];
  }

  @override
  Future<PageResult<Geofence>> listGeofences(GeofenceQuery query) async {
    if (listFailure case final failure?) {
      throw failure;
    }
    final items = zones.skip(query.page * query.size).take(query.size).toList();
    return PageResult(
      items: items,
      page: query.page,
      size: query.size,
      totalElements: zones.length,
      totalPages: zones.isEmpty ? 1 : (zones.length / query.size).ceil(),
    );
  }

  @override
  Future<List<GeofenceAssignment>> getAssignments(
    String geofenceId, {
    bool includeRemoved = false,
  }) async => assignments[geofenceId] ?? const [];

  @override
  Future<List<GeofenceRule>> getRules(
    String geofenceId, {
    bool includeArchived = false,
  }) async {
    if (rulesForbidden.contains(geofenceId)) {
      throw const AppFailure(
        kind: FailureKind.forbidden,
        message: 'no',
        statusCode: 403,
      );
    }
    return rules[geofenceId] ?? const [];
  }

  @override
  Future<PageResult<GeofenceEvent>> searchEvents(
    GeofenceEventQuery query,
  ) async {
    final from = query.from == null ? null : DateTime.parse(query.from!);
    final items = [
      for (final event in events)
        if (event.vehicleId == query.vehicleId &&
            (from == null || !event.occurredAt!.isBefore(from)))
          event,
    ];
    return PageResult(
      items: items,
      page: 0,
      size: query.size,
      totalElements: items.length,
      totalPages: 1,
    );
  }

  @override
  Future<Geofence> getGeofence(String id) async =>
      zones.firstWhere((z) => z.id == id);
}
