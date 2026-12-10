/// A coordinate pair.
class GeoPoint {
  const GeoPoint({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;
}

/// The shape of a geofence. The gateway returns polygons and circles; anything else is kept as [UnknownGeometry]
/// so the screen can list it without drawing it.
sealed class GeofenceGeometry {
  const GeofenceGeometry();
}

final class PolygonGeometry extends GeofenceGeometry {
  const PolygonGeometry(this.vertices);

  /// At least three vertices, in the order the gateway sends them.
  final List<GeoPoint> vertices;
}

final class CircleGeometry extends GeofenceGeometry {
  const CircleGeometry({required this.center, required this.radiusMeters});

  final GeoPoint center;
  final double radiusMeters;
}

final class UnknownGeometry extends GeofenceGeometry {
  const UnknownGeometry(this.type);

  final String type;
}

enum GeofenceStatus {
  active,
  inactive,
  archived,
  unknown;

  static GeofenceStatus fromRaw(String? raw) => switch (raw?.toUpperCase()) {
    'ACTIVE' => active,
    'INACTIVE' => inactive,
    'ARCHIVED' => archived,
    _ => unknown,
  };
}

class Geofence {
  const Geofence({
    required this.id,
    required this.name,
    required this.geometry,
    required this.status,
    this.statusRaw,
    this.companyId,
    this.code,
    this.description,
    this.category,
    this.color,
    this.version,
    this.activeRuleCount,
    this.activeAssignmentCount,
  });

  final String id;
  final String name;
  final GeofenceGeometry geometry;
  final GeofenceStatus status;
  final String? statusRaw;
  final String? companyId;
  final String? code;
  final String? description;

  /// The backend's category (`WAREHOUSE`, `HOT`, …), kept as sent.
  final String? category;

  /// A `#RRGGBB` colour the operator chose, when set.
  final String? color;
  final int? version;
  final int? activeRuleCount;
  final int? activeAssignmentCount;
}

enum GeofenceEventType {
  entered,
  exited,
  stayed,
  unknown;

  static GeofenceEventType fromRaw(String? raw) => switch (raw?.toUpperCase()) {
    'GEOFENCE_ENTERED' || 'ENTRY' || 'ENTER' => entered,
    'GEOFENCE_EXITED' || 'EXIT' => exited,
    'GEOFENCE_STAYED' || 'STAY' => stayed,
    _ => unknown,
  };
}

class GeofenceRuleSchedule {
  const GeofenceRuleSchedule({
    required this.daysOfWeek,
    this.startTime,
    this.endTime,
  });

  final List<String> daysOfWeek;
  final String? startTime;
  final String? endTime;
}

class GeofenceRule {
  const GeofenceRule({
    required this.id,
    required this.name,
    required this.eventType,
    this.eventTypeRaw,
    this.description,
    this.duration,
    this.durationUnit,
    this.timezone,
    this.statusRaw,
    this.schedules = const [],
  });

  final String id;
  final String name;
  final GeofenceEventType eventType;
  final String? eventTypeRaw;
  final String? description;
  final int? duration;
  final String? durationUnit;
  final String? timezone;
  final String? statusRaw;
  final List<GeofenceRuleSchedule> schedules;
}

class GeofenceAssignment {
  const GeofenceAssignment({
    required this.id,
    required this.assignmentType,
    this.vehicleId,
    this.vehicleGroupId,
    this.customerId,
  });

  final String id;

  /// `VEHICLE`, `VEHICLE_GROUP` or `CUSTOMER`, as sent.
  final String assignmentType;
  final String? vehicleId;
  final String? vehicleGroupId;
  final String? customerId;
}

class GeofenceEvent {
  const GeofenceEvent({
    required this.id,
    required this.eventType,
    this.eventTypeRaw,
    this.geofenceId,
    this.ruleId,
    this.vehicleId,
    this.driverId,
    this.occurredAt,
  });

  final String id;
  final GeofenceEventType eventType;
  final String? eventTypeRaw;
  final String? geofenceId;
  final String? ruleId;
  final String? vehicleId;
  final String? driverId;
  final DateTime? occurredAt;
}

/// The filters of the geofence list. [page] is zero-based.
class GeofenceQuery {
  const GeofenceQuery({
    this.companyId,
    this.customerId,
    this.type,
    this.category,
    this.status,
    this.code,
    this.name,
    this.page = 0,
    this.size = 20,
  });

  final String? companyId;
  final String? customerId;

  /// `POLYGON` or `CIRCLE`.
  final String? type;
  final String? category;
  final String? status;
  final String? code;
  final String? name;
  final int page;
  final int size;

  GeofenceQuery copyWith({
    String? companyId,
    String? customerId,
    String? type,
    String? category,
    String? status,
    String? code,
    String? name,
    int? page,
    int? size,
  }) {
    return GeofenceQuery(
      companyId: companyId ?? this.companyId,
      customerId: customerId ?? this.customerId,
      type: type ?? this.type,
      category: category ?? this.category,
      status: status ?? this.status,
      code: code ?? this.code,
      name: name ?? this.name,
      page: page ?? this.page,
      size: size ?? this.size,
    );
  }
}

/// The filters of the geofence event history. Times are days or ISO-8601 instants.
class GeofenceEventQuery {
  const GeofenceEventQuery({
    this.vehicleId,
    this.driverId,
    this.geofenceId,
    this.ruleId,
    this.eventType,
    this.from,
    this.to,
    this.page = 0,
    this.size = 20,
  });

  final String? vehicleId;
  final String? driverId;
  final String? geofenceId;
  final String? ruleId;
  final String? eventType;
  final String? from;
  final String? to;
  final int page;
  final int size;
}
