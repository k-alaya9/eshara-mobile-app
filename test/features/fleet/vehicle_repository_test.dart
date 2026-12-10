import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/features/fleet/data/datasources/vehicle_remote_data_source.dart';
import 'package:fleet_platform_mobile/features/fleet/data/repositories/vehicle_repository_impl.dart';
import 'package:fleet_platform_mobile/features/fleet/domain/entities/vehicle.dart';
import 'package:fleet_platform_mobile/features/tracking/domain/entities/vehicle_location.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_http_adapter.dart';
import '../../support/test_api.dart';

Map<String, Object?> _page(List<Map<String, Object?>> content) => {
  'content': content,
  'number': 0,
  'size': 20,
  'totalElements': content.length,
  'totalPages': content.isEmpty ? 0 : 1,
};

void main() {
  test('search tries the plate, then the name, then the VIN, until one finds something', () async {
    final adapter = FakeHttpAdapter((options, _) {
      if (options.queryParameters.containsKey('plateNumber') ||
          options.queryParameters.containsKey('vehicleModel')) {
        return jsonResponse(200, _page([]));
      }
      return jsonResponse(
        200,
        _page([
          {
            'id': 9,
            'plateNumber': 'DM-9',
            'vin': 'VIN9',
            'lifecycleStatus': 'ACTIVE',
          },
        ]),
      );
    });
    final repository = VehicleRepositoryImpl(
      remote: VehicleRemoteDataSource(apiFor(adapter)),
    );

    final page = await repository.searchVehicles(
      const VehicleQuery(text: 'VIN9'),
    );

    expect(page.items.single.id, '9');
    expect(page.items.single.vin, 'VIN9');
    expect(adapter.requests, hasLength(3));
    expect(adapter.requests.first.queryParameters['plateNumber'], 'VIN9');
    expect(adapter.requests[1].queryParameters['vehicleModel'], 'VIN9');
    expect(adapter.requests.last.queryParameters['vin'], 'VIN9');
    expect(adapter.requests.last.queryParameters['sort'], 'plateNumber,asc');
  });

  test(
    'the list is requested with paging and the filters the user chose',
    () async {
      final adapter = FakeHttpAdapter((_, _) => jsonResponse(200, _page([])));
      final repository = VehicleRepositoryImpl(
        remote: VehicleRemoteDataSource(apiFor(adapter)),
      );

      await repository.searchVehicles(
        const VehicleQuery(
          customerId: '3',
          lifecycleStatus: 'ACTIVE',
          page: 2,
          size: 50,
          sort: VehicleSort.updatedDesc,
        ),
      );

      final query = adapter.requests.single.queryParameters;
      expect(query['customerId'], '3');
      expect(query['lifecycleStatus'], 'ACTIVE');
      expect(query['page'], 2);
      expect(query['size'], 50);
      expect(query['sort'], 'updatedAt,desc');
      expect(
        query.containsKey('branchId'),
        isFalse,
        reason: 'unset filters are not sent',
      );
    },
  );

  test('a vehicle maps its last known position as a snapshot and invents nothing missing', () async {
    final adapter = FakeHttpAdapter(
      (_, _) => jsonResponse(200, {
        'id': 7,
        'plateNumber': 'DM-7',
        'lifecycleStatus': 'MAINTENANCE',
        'trackingStatus': 'MOVING',
        'tracking': {
          'latitude': 33.51,
          'longitude': 36.27,
          'speed': 42,
          'ignition': true,
          'recordedAt': '2026-10-23T10:00:00Z',
        },
      }),
    );
    final repository = VehicleRepositoryImpl(
      remote: VehicleRemoteDataSource(apiFor(adapter)),
    );

    final vehicle = await repository.getVehicle('7');

    expect(vehicle.lifecycle, VehicleLifecycle.maintenance);
    expect(vehicle.trackingStatus, TrackingStatus.moving);
    expect(vehicle.vin, isNull, reason: 'a missing field stays null');
    expect(vehicle.lastLocation?.source, LocationSource.snapshot);
    expect(vehicle.lastLocation?.speedKmh, 42);
    expect(
      vehicle.lastLocation?.isLiveAt(
        DateTime.now().toUtc(),
        const Duration(minutes: 5),
      ),
      isFalse,
    );
  });

  test('a vehicle without coordinates has no position at all', () async {
    final adapter = FakeHttpAdapter(
      (_, _) => jsonResponse(200, {
        'id': 7,
        'plateNumber': 'DM-7',
        'tracking': {'speed': 0},
      }),
    );
    final repository = VehicleRepositoryImpl(
      remote: VehicleRemoteDataSource(apiFor(adapter)),
    );

    final vehicle = await repository.getVehicle('7');

    expect(vehicle.lastLocation, isNull);
  });

  test('no driver assigned is an empty answer, not an error', () async {
    final adapter = FakeHttpAdapter((_, _) => jsonResponse(204));
    final repository = VehicleRepositoryImpl(
      remote: VehicleRemoteDataSource(apiFor(adapter)),
    );

    expect(await repository.getCurrentDriver('7'), isNull);
  });

  test(
    'a list answered without content is malformed, never an empty list',
    () async {
      final adapter = FakeHttpAdapter(
        (_, _) => jsonResponse(200, {'items': []}),
      );
      final repository = VehicleRepositoryImpl(
        remote: VehicleRemoteDataSource(apiFor(adapter)),
      );

      await expectLater(
        repository.searchVehicles(const VehicleQuery()),
        throwsA(
          isA<AppFailure>().having(
            (f) => f.kind,
            'kind',
            FailureKind.malformedResponse,
          ),
        ),
      );
    },
  );
}
