import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/features/trips/data/datasources/trip_remote_data_source.dart';
import 'package:fleet_platform_mobile/features/trips/data/repositories/trip_repository_impl.dart';
import 'package:fleet_platform_mobile/features/trips/domain/entities/trip.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_http_adapter.dart';
import '../../support/test_api.dart';

void main() {
  test('the trip report is the list source (INTEGRATION_CONTRACT §8.2), and says so', () async {
    final adapter = FakeHttpAdapter((options, _) {
      if (options.path == '/trip-service/trips') {
        fail('the trip service is only the fallback');
      }
      return jsonResponse(200, {
        'content': [
          {
            'tripId': 't1',
            'tripNumber': 'T-1',
            'vehicleId': '7',
            'vehiclePlate': 'DM-1',
            'status': 'COMPLETED',
            'distanceKm': 12.5,
            'durationMinutes': 40,
          },
        ],
        'page': 0,
        'size': 20,
        'totalElements': 1,
        'totalPages': 1,
      });
    });
    final repository = TripRepositoryImpl(
      remote: TripRemoteDataSource(apiFor(adapter)),
    );

    final result = await repository.searchTrips(
      const TripQuery(from: '2026-09-01', customerId: '3'),
    );

    expect(result.source, TripSource.reportService);
    expect(result.page.items.single.id, 't1');
    expect(result.page.items.single.distanceKm, 12.5);
    expect(result.page.items.single.status, TripStatus.completed);
    final report = adapter.requestsTo('/reports/api/v1/reports/trips').single;
    expect(
      report.queryParameters['companyId'],
      '3',
      reason: 'the report takes companyId, not customerId',
    );
    expect(report.queryParameters.containsKey('customerId'), isFalse);
  });

  for (final refusal in [
    (status: 403, code: 'ACCESS_DENIED', name: 'no REPORT_READ'),
    (status: 503, code: 'GATEWAY-006', name: 'report service down'),
  ]) {
    test('${refusal.name}: the trip service answers instead', () async {
      final adapter = FakeHttpAdapter((options, _) {
        if (options.path == '/reports/api/v1/reports/trips') {
          return jsonResponse(refusal.status, {'ErrorCode': refusal.code});
        }
        return jsonResponse(200, {
          'content': [
            {
              'id': 'x1',
              'vehicleId': 7,
              'status': 'RUNNING',
              'startTime': '2026-09-01T06:00:00Z',
            },
          ],
          'page': 0,
          'size': 20,
          'totalElements': 1,
          'totalPages': 1,
        });
      });
      final repository = TripRepositoryImpl(
        remote: TripRemoteDataSource(apiFor(adapter)),
      );

      final result = await repository.searchTrips(
        const TripQuery(from: '2026-09-01'),
      );

      expect(result.source, TripSource.tripService);
      expect(result.page.items.single.status, TripStatus.running);
      expect(result.page.items.single.vehicleId, '7');
    });
  }

  test('any other report failure is reported, not hidden', () async {
    final adapter = FakeHttpAdapter(
      (_, _) => jsonResponse(400, {'ErrorCode': 'BR000'}),
    );
    final repository = TripRepositoryImpl(
      remote: TripRemoteDataSource(apiFor(adapter)),
    );

    await expectLater(
      repository.searchTrips(const TripQuery(from: '2026-09-01')),
      throwsA(
        isA<AppFailure>().having((f) => f.kind, 'kind', FailureKind.validation),
      ),
    );
    expect(adapter.requestsTo('/trip-service/trips'), isEmpty);
  });

  test(
    'a route without a points array is malformed, not an empty route',
    () async {
      final adapter = FakeHttpAdapter(
        (_, _) => jsonResponse(200, {'unexpected': []}),
      );
      final repository = TripRepositoryImpl(
        remote: TripRemoteDataSource(apiFor(adapter)),
      );

      await expectLater(
        repository.getRoute('x1'),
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

  test('a running trip answered with 404 is no running trip', () async {
    final adapter = FakeHttpAdapter(
      (_, _) => jsonResponse(404, {'code': 'RN000'}),
    );
    final repository = TripRepositoryImpl(
      remote: TripRemoteDataSource(apiFor(adapter)),
    );

    expect(await repository.getActiveTrip('7'), isNull);
  });
}
