import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/features/geofences/data/models/geofence_dto.dart';
import 'package:fleet_platform_mobile/features/geofences/domain/entities/geofence.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a polygon keeps its vertices in order', () {
    final geometry = GeofenceDto.geometryOf({
      'type': 'POLYGON',
      'coordinates': [
        {'latitude': 33.51, 'longitude': 36.27},
        {'latitude': 33.51, 'longitude': 36.28},
        {'latitude': 33.52, 'longitude': 36.28},
      ],
    });

    expect(geometry, isA<PolygonGeometry>());
    expect((geometry as PolygonGeometry).vertices.map((p) => p.longitude), [
      36.27,
      36.28,
      36.28,
    ]);
  });

  test('a circle keeps its centre and radius', () {
    final geometry = GeofenceDto.geometryOf({
      'type': 'CIRCLE',
      'center': {'latitude': 33.5138, 'longitude': 36.2765},
      'radiusMeters': 250,
    });

    expect(geometry, isA<CircleGeometry>());
    expect((geometry as CircleGeometry).radiusMeters, 250);
  });

  test('a geometry type the app does not draw is kept as unknown, not forced into a circle', () {
    final geometry = GeofenceDto.geometryOf({
      'type': 'LINESTRING',
      'coordinates': [],
    });

    expect(geometry, isA<UnknownGeometry>());
    expect((geometry as UnknownGeometry).type, 'LINESTRING');
  });

  test('a polygon with fewer than three vertices is malformed', () {
    expect(
      () => GeofenceDto.geometryOf({
        'type': 'POLYGON',
        'coordinates': [
          {'latitude': 33.5, 'longitude': 36.2},
          {'latitude': 33.6, 'longitude': 36.3},
        ],
      }),
      throwsA(
        isA<AppFailure>().having(
          (f) => f.kind,
          'kind',
          FailureKind.malformedResponse,
        ),
      ),
    );
  });

  test('a coordinate outside the globe is malformed', () {
    expect(
      () => GeofenceDto.geometryOf({
        'type': 'CIRCLE',
        'center': {'latitude': 123, 'longitude': 36.2},
        'radiusMeters': 10,
      }),
      throwsA(isA<AppFailure>()),
    );
  });

  test('a geofence maps status and category, keeping the raw values', () {
    final geofence = GeofenceDto.fromJson({
      'id': 4,
      'name': 'Depot',
      'status': 'SUSPENDED',
      'category': 'WAREHOUSE',
      'geometry': {
        'type': 'CIRCLE',
        'center': {'latitude': 33.5, 'longitude': 36.2},
        'radiusMeters': 50,
      },
    }).toEntity();

    expect(geofence.id, '4');
    expect(geofence.status, GeofenceStatus.unknown);
    expect(geofence.statusRaw, 'SUSPENDED');
    expect(geofence.category, 'WAREHOUSE');
  });

  test('event types map the backend names, and unknown ones stay unknown', () {
    expect(
      GeofenceEventType.fromRaw('GEOFENCE_ENTERED'),
      GeofenceEventType.entered,
    );
    expect(
      GeofenceEventType.fromRaw('GEOFENCE_EXITED'),
      GeofenceEventType.exited,
    );
    expect(GeofenceEventType.fromRaw('DWELL'), GeofenceEventType.unknown);
  });
}
