import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/features/dashboard/data/repositories/dashboard_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_http_adapter.dart';
import '../../support/test_api.dart';

void main() {
  test('an unsupported period is refused before any request is sent', () async {
    final adapter = FakeHttpAdapter((_, _) => jsonResponse(200, {}));
    final repository = DashboardRepositoryImpl(api: apiFor(adapter));

    await expectLater(
      repository.getSummary(period: '1y'),
      throwsA(
        isA<AppFailure>().having((f) => f.kind, 'kind', FailureKind.validation),
      ),
    );
    expect(adapter.requests, isEmpty);
  });

  test('the summary maps counts by status and keeps the map points that have coordinates', () async {
    final adapter = FakeHttpAdapter(
      (_, _) => jsonResponse(200, {
        'period': 'today',
        'kpis': {
          'vehicles': {'total': 40, 'active': 35, 'maintenance': 2},
          'openIncidents': {'total': 3},
          'criticalAlerts': {'count': 5, 'previous': 4},
        },
        // The deployed service answers a map keyed by the live status (UPPER_CASE).
        'vehiclesByStatus': {'MOVING': 19, 'STOPPED': 8, 'offline': 5},
        'incidentsByStatus': [
          {'status': 'NEW', 'count': 1},
        ],
        'map': [
          {'id': '7', 'lat': 33.5, 'lon': 36.2, 'live': 'MOVING'},
          {'id': '8', 'lat': 33.5},
        ],
        'serverNow': '2026-10-23T10:00:00Z',
      }),
    );
    final repository = DashboardRepositoryImpl(api: apiFor(adapter));

    final summary = await repository.getSummary();

    expect(summary.kpis.vehiclesTotal, 40);
    expect(summary.kpis.criticalAlerts, 5);
    expect(
      summary.kpis.devicesConnected,
      isNull,
      reason: 'a KPI the server did not send stays null',
    );
    expect(summary.vehiclesByStatus, {
      'MOVING': 19,
      'STOPPED': 8,
      'OFFLINE': 5,
    });
    expect(summary.incidentsByStatus, {'NEW': 1});
    expect(summary.mapPoints.map((p) => p.vehicleId), [
      '7',
    ], reason: 'a point without a longitude is dropped');
    expect(adapter.requests.single.queryParameters['period'], 'today');
  });

  test('a list of {status, count} rows is still read for vehicles', () {
    final summary = DashboardRepositoryImpl.summaryFromJson({
      'vehiclesByStatus': [
        {'status': 'idle', 'count': 3},
      ],
    });
    expect(summary.vehiclesByStatus, {'IDLE': 3});
  });

  test('maintenance plan counts come from maintenance/summary', () async {
    final adapter = FakeHttpAdapter(
      (_, _) => jsonResponse(200, {
        'plans': {'overdue': 2, 'dueSoon': 1, 'ok': 9},
      }),
    );
    final counts = await DashboardRepositoryImpl(api: apiFor(adapter))
        .getMaintenancePlanCounts();

    expect((counts.overdue, counts.dueSoon, counts.waiting), (2, 1, 3));
    expect(
      adapter.requests.single.path,
      '/dashboard/api/v1/dashboard/maintenance/summary',
    );
  });

  test('due plans are read per vehicle, overdue and due-soon only, the most used first', () async {
    final adapter = FakeHttpAdapter((options, _) {
      if (options.path == '/fleet-service/api/v1/vehicles') {
        return jsonResponse(200, {
          'content': [
            {'id': 4, 'plateNumber': '145-8890', 'vehicleModel': 'شاحنة 04'},
            {'id': 9, 'plateNumber': '668-2093'},
          ],
          'page': 0,
          'size': 50,
          'totalElements': 2,
          'totalPages': 1,
        });
      }
      if (options.path.endsWith('/4/maintenance-plans')) {
        return jsonResponse(200, [
          {
            'id': 1,
            'name': 'تغيير زيت',
            'maintenanceType': 'OIL_CHANGE',
            'intervalKm': 5000,
            'due': {'status': 'OVERDUE', 'remainingKm': -620},
          },
          {
            'id': 2,
            'maintenanceType': 'TIRES',
            'due': {'status': 'OK', 'remainingKm': 9000},
          },
        ]);
      }
      return jsonResponse(200, [
        {
          'id': 3,
          'maintenanceType': 'INSPECTION',
          'intervalDays': 180,
          'due': {'status': 'DUE_SOON', 'remainingDays': 6},
        },
        {
          'id': 5,
          'active': false,
          'due': {'status': 'OVERDUE'},
        },
      ]);
    });

    final items = await DashboardRepositoryImpl(api: apiFor(adapter))
        .getDuePlans();

    expect(items.map((i) => i.planId), ['1', '3']);
    expect(items.first.vehiclePlate, '145-8890');
    expect(items.first.vehicleName, 'شاحنة 04');
    expect(items.first.remainingKm, -620);
    expect(items.first.isOverdue, isTrue);
    expect(items.last.remainingDays, 6);
    expect(items.last.isOverdue, isFalse);
  });
}
