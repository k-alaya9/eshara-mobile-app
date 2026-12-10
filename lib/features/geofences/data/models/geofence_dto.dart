import '../../../../core/errors/app_failure.dart';
import '../../../../core/network/json_reader.dart';
import '../../domain/entities/geofence.dart';

/// `GET /geofences-service/api/v1/geofences` items and `GET …/{id}`.
///
/// The gateway answered 503 for this service when the contract was last checked, so these fields come from the
/// Postman request bodies and the web client's adapter, not from a recorded response.
class GeofenceDto {
  const GeofenceDto({
    required this.id,
    required this.name,
    this.fields = const {},
  });

  factory GeofenceDto.fromJson(JsonMap json) {
    final id = JsonReader.string(json, 'id');
    final name = JsonReader.string(json, 'name');
    if (id == null || name == null) {
      throw AppFailure.malformed('geofence');
    }
    return GeofenceDto(id: id, name: name, fields: json);
  }

  final String id;
  final String name;
  final JsonMap fields;

  Geofence toEntity() {
    final json = fields;
    final statusRaw = JsonReader.string(json, 'status');
    return Geofence(
      id: id,
      name: name,
      geometry: geometryOf(JsonReader.optionalObject(json, 'geometry')),
      status: GeofenceStatus.fromRaw(statusRaw),
      statusRaw: statusRaw,
      companyId: JsonReader.string(json, 'companyId'),
      code: JsonReader.string(json, 'code'),
      description: JsonReader.string(json, 'description'),
      category: JsonReader.string(json, 'category'),
      color: JsonReader.string(json, 'color'),
      version: JsonReader.integer(json, 'version'),
      activeRuleCount: JsonReader.integer(json, 'activeRuleCount'),
      activeAssignmentCount: JsonReader.integer(json, 'activeAssignmentCount'),
    );
  }

  /// Polygons and circles are read; any other type becomes [UnknownGeometry]. A geometry that claims a known type
  /// but lacks its coordinates is malformed, not silently unknown.
  static GeofenceGeometry geometryOf(JsonMap? geometry) {
    if (geometry == null) {
      return const UnknownGeometry('none');
    }
    final type = (JsonReader.string(geometry, 'type') ?? '').toUpperCase();
    switch (type) {
      case 'POLYGON':
        final coordinates = JsonReader.objectsAt(
          geometry,
          'coordinates',
          context: 'geofence polygon',
        );
        final vertices = [
          for (final point in coordinates) _pointOf(point, 'geofence polygon'),
        ];
        if (vertices.length < 3) {
          throw AppFailure.malformed('geofence polygon');
        }
        return PolygonGeometry(vertices);
      case 'CIRCLE':
        final center = JsonReader.optionalObject(geometry, 'center');
        final radius = JsonReader.number(geometry, 'radiusMeters');
        if (center == null || radius == null || radius <= 0) {
          throw AppFailure.malformed('geofence circle');
        }
        return CircleGeometry(
          center: _pointOf(center, 'geofence circle'),
          radiusMeters: radius,
        );
      default:
        return UnknownGeometry(type.isEmpty ? 'unknown' : type);
    }
  }

  static GeoPoint _pointOf(JsonMap json, String context) {
    final latitude = JsonReader.number(json, 'latitude');
    final longitude = JsonReader.number(json, 'longitude');
    if (latitude == null || longitude == null) {
      throw AppFailure.malformed(context);
    }
    if (latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      throw AppFailure.malformed(context);
    }
    return GeoPoint(latitude: latitude, longitude: longitude);
  }
}

/// One rule of a geofence.
class GeofenceRuleDto {
  const GeofenceRuleDto({
    required this.id,
    required this.name,
    required this.json,
  });

  factory GeofenceRuleDto.fromJson(JsonMap json) {
    final id = JsonReader.string(json, 'id');
    if (id == null) {
      throw AppFailure.malformed('geofence rule');
    }
    return GeofenceRuleDto(
      id: id,
      name: JsonReader.string(json, 'name') ?? '',
      json: json,
    );
  }

  final String id;
  final String name;
  final JsonMap json;

  GeofenceRule toEntity() {
    final eventTypeRaw = JsonReader.string(json, 'eventType');
    return GeofenceRule(
      id: id,
      name: name,
      eventType: GeofenceEventType.fromRaw(eventTypeRaw),
      eventTypeRaw: eventTypeRaw,
      description: JsonReader.string(json, 'description'),
      duration: JsonReader.integer(json, 'duration'),
      durationUnit: JsonReader.string(json, 'durationUnit'),
      timezone: JsonReader.string(json, 'timezone'),
      statusRaw: JsonReader.string(json, 'status'),
      schedules: [
        for (final schedule in JsonReader.objectsAt(
          json,
          'schedules',
          context: 'geofence rule',
        ))
          GeofenceRuleSchedule(
            daysOfWeek: _strings(schedule['daysOfWeek']),
            startTime: JsonReader.string(schedule, 'startTime'),
            endTime: JsonReader.string(schedule, 'endTime'),
          ),
      ],
    );
  }

  static List<String> _strings(Object? value) {
    if (value is! List) {
      return const [];
    }
    return [
      for (final entry in value)
        if (entry is String) entry,
    ];
  }
}

class GeofenceAssignmentDto {
  const GeofenceAssignmentDto({required this.id, required this.json});

  factory GeofenceAssignmentDto.fromJson(JsonMap json) {
    final id = JsonReader.string(json, 'id');
    if (id == null) {
      throw AppFailure.malformed('geofence assignment');
    }
    return GeofenceAssignmentDto(id: id, json: json);
  }

  final String id;
  final JsonMap json;

  GeofenceAssignment toEntity() => GeofenceAssignment(
    id: id,
    assignmentType: JsonReader.string(json, 'assignmentType') ?? 'UNKNOWN',
    vehicleId: JsonReader.string(json, 'vehicleId'),
    vehicleGroupId: JsonReader.string(json, 'vehicleGroupId'),
    customerId: JsonReader.string(json, 'customerId'),
  );
}

class GeofenceEventDto {
  const GeofenceEventDto({required this.id, required this.json});

  factory GeofenceEventDto.fromJson(JsonMap json) {
    final id = JsonReader.string(json, 'id');
    if (id == null) {
      throw AppFailure.malformed('geofence event');
    }
    return GeofenceEventDto(id: id, json: json);
  }

  final String id;
  final JsonMap json;

  GeofenceEvent toEntity() {
    final eventTypeRaw = JsonReader.string(json, 'eventType');
    return GeofenceEvent(
      id: id,
      eventType: GeofenceEventType.fromRaw(eventTypeRaw),
      eventTypeRaw: eventTypeRaw,
      geofenceId: JsonReader.string(json, 'geofenceId'),
      ruleId: JsonReader.string(json, 'ruleId'),
      vehicleId: JsonReader.string(json, 'vehicleId'),
      driverId: JsonReader.string(json, 'driverId'),
      occurredAt:
          JsonReader.dateTime(json, 'occurredAt') ??
          JsonReader.dateTime(json, 'eventTime'),
    );
  }
}
