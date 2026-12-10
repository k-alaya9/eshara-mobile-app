import 'dart:async';
import 'dart:math' as math;

import 'package:get/get.dart';

import '../../../../core/cache/cache_store.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/state/view_status.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../fleet/domain/entities/fleet_vehicle.dart';
import '../../../fleet/domain/repositories/vehicle_repository.dart';
import '../../../fleet/presentation/controllers/fleet_controller.dart';
import '../../domain/entities/geofence.dart';
import '../../domain/repositories/geofence_repository.dart';

enum ZonePresence { inside, outside, unknown }

/// What M11 shows of one zone: its shape and the triggers of its active rules. [rulesKnown] is false when the rules
/// could not be read (no `ALERT_RULE_READ`, say); the description then leaves the triggers out.
class VehicleZone {
  const VehicleZone({
    required this.id,
    required this.name,
    required this.geometry,
    this.category,
    this.color,
    this.triggers = const {},
    this.scheduled = false,
    this.rulesKnown = true,
  });

  final String id;
  final String name;
  final GeofenceGeometry geometry;
  final String? category;
  final String? color;
  final Set<GeofenceEventType> triggers;
  final bool scheduled;
  final bool rulesKnown;

  /// A forbidden or hot zone (M11 «severity»).
  bool get critical => switch (category?.toUpperCase()) {
    'FORBIDDEN' || 'HOT' || 'BORDER' => true,
    _ => false,
  };
}

/// Whether [latitude], [longitude] lie in [geometry]: a circle by great-circle distance, a polygon by ray casting.
bool zoneContains(
  GeofenceGeometry geometry,
  double latitude,
  double longitude,
) {
  switch (geometry) {
    case CircleGeometry(:final center, :final radiusMeters):
      return _metres(center.latitude, center.longitude, latitude, longitude) <=
          radiusMeters;
    case PolygonGeometry(:final vertices):
      if (vertices.length < 3) {
        return false;
      }
      var inside = false;
      for (var i = 0, j = vertices.length - 1; i < vertices.length; j = i++) {
        final a = vertices[i];
        final b = vertices[j];
        final crosses =
            (a.latitude > latitude) != (b.latitude > latitude) &&
            longitude <
                (b.longitude - a.longitude) *
                        (latitude - a.latitude) /
                        (b.latitude - a.latitude) +
                    a.longitude;
        if (crosses) {
          inside = !inside;
        }
      }
      return inside;
    case UnknownGeometry():
      return false;
  }
}

double _metres(double lat1, double lon1, double lat2, double lon2) {
  const earth = 6371000.0;
  double rad(double deg) => deg * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLon = rad(lon2 - lon1);
  final h =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat1)) *
          math.cos(rad(lat2)) *
          math.pow(math.sin(dLon / 2), 2);
  return 2 * earth * math.asin(math.sqrt(h));
}

/// Whether a zone with these assignments covers the vehicle: no assignment means every vehicle of the company; else
/// the vehicle itself, its group or its company (M11 «directly, its group, or all vehicles»).
bool zoneAppliesTo(
  List<GeofenceAssignment> assignments, {
  required String vehicleId,
  String? groupId,
  String? companyId,
}) {
  if (assignments.isEmpty) {
    return true;
  }
  return assignments.any(
    (a) => switch (a.assignmentType.toUpperCase()) {
      'VEHICLE' => a.vehicleId == vehicleId,
      'VEHICLE_GROUP' => groupId != null && a.vehicleGroupId == groupId,
      'CUSTOMER' => a.customerId == null || a.customerId == companyId,
      _ => false,
    },
  );
}

/// M11: the zones that apply to one vehicle, on a map and in a list, with whether the vehicle is in each one and its
/// last 10 entries and exits of the past 7 days. Read only.
///
/// The backend has no «zones of a vehicle» call: the company's active zones are listed and each zone's assignments
/// read (the web does the same). Inside / outside comes from the vehicle's last position; a vehicle offline for more
/// than 10 minutes reads «unknown» (M11 rule 3).
class VehicleZonesController extends GetxController {
  VehicleZonesController({
    GeofenceRepository? geofences,
    VehicleRepository? vehicles,
    AuthController? auth,
    CacheStore? cache,
    DateTime Function()? clock,
    this.initialVehicleId,
    this.parallel = 6,
  }) : _injectedGeofences = geofences,
       _injectedVehicles = vehicles,
       _injectedAuth = auth,
       _injectedCache = cache,
       _clock = clock ?? DateTime.now;

  static const maxZonePages = 10;
  static const eventDays = 7;
  static const eventCount = 10;

  final String? initialVehicleId;
  final int parallel;
  final GeofenceRepository? _injectedGeofences;
  final VehicleRepository? _injectedVehicles;
  final AuthController? _injectedAuth;
  final CacheStore? _injectedCache;
  final DateTime Function() _clock;

  GeofenceRepository get _geofences =>
      _injectedGeofences ?? Get.find<GeofenceRepository>();
  VehicleRepository get _vehicles =>
      _injectedVehicles ?? Get.find<VehicleRepository>();
  AuthController get _auth => _injectedAuth ?? Get.find<AuthController>();
  CacheStore get _cache => _injectedCache ?? Get.find<CacheStore>();
  FleetController? get _fleet =>
      Get.isRegistered<FleetController>() ? Get.find<FleetController>() : null;

  late String? _vehicleId = initialVehicleId;
  String? get vehicleId => _vehicleId;

  final zones = <VehicleZone>[].obs;
  final events = <GeofenceEvent>[].obs;
  final status = ViewStatus.idle.obs;
  final failure = Rxn<AppFailure>();
  final offline = false.obs;
  final lastSync = Rxn<DateTime>();

  /// The zone the map is framed on (null: all of them).
  final focused = RxnString();

  Future<void>? _inFlight;

  FleetVehicle? get vehicle {
    final id = _vehicleId;
    return id == null ? null : _fleet?.vehicle(id);
  }

  ZonePresence presenceIn(VehicleZone zone) {
    final current = vehicle;
    final now = _fleet?.now.value ?? _clock().toUtc();
    if (current == null ||
        !current.hasPosition ||
        current.statusAt(now) == VehicleLiveStatus.offline) {
      return ZonePresence.unknown;
    }
    return zoneContains(zone.geometry, current.latitude!, current.longitude!)
        ? ZonePresence.inside
        : ZonePresence.outside;
  }

  /// The zones the vehicle is in first, then by name (M11).
  List<VehicleZone> get sorted {
    final list = [...zones]
      ..sort((a, b) {
        final ai = presenceIn(a) == ZonePresence.inside ? 0 : 1;
        final bi = presenceIn(b) == ZonePresence.inside ? 0 : 1;
        return ai != bi ? ai - bi : a.name.compareTo(b.name);
      });
    return list;
  }

  String nameOf(String? geofenceId) =>
      zones.where((z) => z.id == geofenceId).firstOrNull?.name ?? '';

  @override
  void onInit() {
    super.onInit();
    final argument = Get.arguments;
    if (_vehicleId == null && argument is String) {
      _vehicleId = argument;
    }
    _restoreCache();
  }

  @override
  void onReady() {
    super.onReady();
    unawaited(load());
  }

  void focus(String? zoneId) => focused.value = zoneId;

  Future<void> load() =>
      _inFlight ??= _load().whenComplete(() => _inFlight = null);

  Future<void> _load() async {
    final id = _vehicleId;
    if (id == null) {
      return;
    }
    status.value = zones.isEmpty ? ViewStatus.loading : ViewStatus.refreshing;
    try {
      final vehicle = await _vehicles.getVehicle(id);
      final companyId = vehicle.companyId ?? _auth.current?.user.companyId;
      final all = <Geofence>[];
      for (var page = 0; page < maxZonePages; page++) {
        final result = await _geofences.listGeofences(
          GeofenceQuery(
            companyId: companyId,
            status: 'ACTIVE',
            page: page,
            size: 100,
          ),
        );
        all.addAll(
          result.items.where(
            (g) =>
                g.status == GeofenceStatus.active &&
                (companyId == null ||
                    g.companyId == null ||
                    g.companyId == companyId),
          ),
        );
        if (!result.hasNext) {
          break;
        }
      }
      final applies = await _pool(all, (zone) async {
        final assignments = zone.activeAssignmentCount == 0
            ? const <GeofenceAssignment>[]
            : await _geofences.getAssignments(zone.id);
        return zoneAppliesTo(
          assignments,
          vehicleId: id,
          groupId: vehicle.groupId,
          companyId: companyId,
        );
      });
      final linked = [
        for (final (index, zone) in all.indexed)
          if (applies[index]) zone,
      ];
      final views = await _pool(linked, _viewOf);
      final recent = await _recentEvents(id);
      zones.assignAll(views);
      events.assignAll(recent);
      offline.value = false;
      failure.value = null;
      lastSync.value = _clock().toUtc();
      status.value = zones.isEmpty ? ViewStatus.empty : ViewStatus.success;
      await _saveCache();
    } on AppFailure catch (error) {
      failure.value = error;
      offline.value =
          error.kind == FailureKind.network ||
          error.kind == FailureKind.timeout;
      status.value = zones.isEmpty ? ViewStatus.error : ViewStatus.success;
    }
  }

  Future<VehicleZone> _viewOf(Geofence zone) async {
    var known = true;
    var rules = const <GeofenceRule>[];
    if (zone.activeRuleCount != 0) {
      try {
        rules = [
          for (final rule in await _geofences.getRules(zone.id))
            if (rule.statusRaw?.toUpperCase() != 'INACTIVE') rule,
        ];
      } on AppFailure {
        known = false;
      }
    }
    return VehicleZone(
      id: zone.id,
      name: zone.name,
      geometry: zone.geometry,
      category: zone.category,
      color: zone.color,
      triggers: {for (final rule in rules) rule.eventType},
      scheduled: rules.any((rule) => rule.schedules.isNotEmpty),
      rulesKnown: known,
    );
  }

  /// The last [eventCount] crossings of the past [eventDays] days, newest first. A failed read leaves them out.
  Future<List<GeofenceEvent>> _recentEvents(String vehicleId) async {
    final now = _clock().toUtc();
    try {
      final page = await _geofences.searchEvents(
        GeofenceEventQuery(
          vehicleId: vehicleId,
          from: now.subtract(const Duration(days: eventDays)).toIso8601String(),
          to: now.toIso8601String(),
          size: 50,
        ),
      );
      final list =
          [
            for (final event in page.items)
              if (event.eventType != GeofenceEventType.unknown) event,
          ]..sort(
            (a, b) => (b.occurredAt ?? DateTime(0)).compareTo(
              a.occurredAt ?? DateTime(0),
            ),
          );
      return list.take(eventCount).toList();
    } on AppFailure {
      return const [];
    }
  }

  Future<List<T>> _pool<S, T>(
    List<S> inputs,
    Future<T> Function(S) task,
  ) async {
    final results = <T>[];
    for (var start = 0; start < inputs.length; start += parallel) {
      results.addAll(
        await Future.wait([
          for (final input in inputs.skip(start).take(parallel)) task(input),
        ]),
      );
    }
    return results;
  }

  String? get _cacheKey {
    final user = _auth.current?.user;
    final id = _vehicleId;
    return user == null || id == null
        ? null
        : 'zones:${user.id}:${user.companyId ?? '-'}:$id';
  }

  void _restoreCache() {
    final key = _cacheKey;
    final entry = key == null ? null : _cache.read(key);
    if (entry == null) {
      return;
    }
    try {
      zones.assignAll([
        for (final json in entry.data['zones'] as List)
          _zoneFromJson(json as Map<String, dynamic>),
      ]);
      events.assignAll([
        for (final json in entry.data['events'] as List)
          _eventFromJson(json as Map<String, dynamic>),
      ]);
      lastSync.value = entry.savedAt;
      status.value = zones.isEmpty ? ViewStatus.empty : ViewStatus.success;
    } on Object {
      zones.clear();
      events.clear();
    }
  }

  Future<void> _saveCache() async {
    final key = _cacheKey;
    if (key == null) {
      return;
    }
    await _cache.write(key, {
      'zones': [for (final zone in zones) _zoneToJson(zone)],
      'events': [
        for (final event in events)
          {
            'id': event.id,
            'type': event.eventType.name,
            'geofenceId': event.geofenceId,
            'occurredAt': event.occurredAt?.toIso8601String(),
          },
      ],
    }, _clock().toUtc());
  }

  static Map<String, dynamic> _zoneToJson(VehicleZone zone) => {
    'id': zone.id,
    'name': zone.name,
    'category': zone.category,
    'color': zone.color,
    'triggers': [for (final t in zone.triggers) t.name],
    'scheduled': zone.scheduled,
    'rulesKnown': zone.rulesKnown,
    'geometry': switch (zone.geometry) {
      CircleGeometry(:final center, :final radiusMeters) => {
        'type': 'CIRCLE',
        'lat': center.latitude,
        'lon': center.longitude,
        'radius': radiusMeters,
      },
      PolygonGeometry(:final vertices) => {
        'type': 'POLYGON',
        'points': [
          for (final p in vertices) [p.latitude, p.longitude],
        ],
      },
      UnknownGeometry(:final type) => {'type': type},
    },
  };

  static VehicleZone _zoneFromJson(Map<String, dynamic> json) {
    final geometry = json['geometry'] as Map<String, dynamic>;
    final type = geometry['type'] as String? ?? '';
    return VehicleZone(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      category: json['category'] as String?,
      color: json['color'] as String?,
      triggers: {
        for (final t in json['triggers'] as List)
          GeofenceEventType.values.byName(t as String),
      },
      scheduled: json['scheduled'] as bool? ?? false,
      rulesKnown: json['rulesKnown'] as bool? ?? true,
      geometry: switch (type) {
        'CIRCLE' => CircleGeometry(
          center: GeoPoint(
            latitude: (geometry['lat'] as num).toDouble(),
            longitude: (geometry['lon'] as num).toDouble(),
          ),
          radiusMeters: (geometry['radius'] as num).toDouble(),
        ),
        'POLYGON' => PolygonGeometry([
          for (final p in geometry['points'] as List)
            GeoPoint(
              latitude: ((p as List)[0] as num).toDouble(),
              longitude: (p[1] as num).toDouble(),
            ),
        ]),
        _ => UnknownGeometry(type),
      },
    );
  }

  static GeofenceEvent _eventFromJson(Map<String, dynamic> json) {
    final type = GeofenceEventType.values.byName(json['type'] as String);
    return GeofenceEvent(
      id: json['id'] as String,
      eventType: type,
      geofenceId: json['geofenceId'] as String?,
      occurredAt: json['occurredAt'] is String
          ? DateTime.tryParse(json['occurredAt'] as String)
          : null,
    );
  }
}
