import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/features/geofences/domain/entities/geofence.dart';
import 'package:fleet_platform_mobile/features/geofences/presentation/vehicle_zones/vehicle_zones_controller.dart';
import 'package:fleet_platform_mobile/features/maintenance/data/maintenance_repository_impl.dart';
import 'package:fleet_platform_mobile/features/maintenance/domain/maintenance.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../../support/app_harness.dart';
import '../../support/fake_http_adapter.dart';
import '../../support/fake_maintenance_zones.dart';
import '../../support/test_api.dart';

void main() {
  group('maintenance data', () {
    test('plans: inactive ones are left out, the due block is read, the closer condition wins', () async {
      final adapter = FakeHttpAdapter((options, index) {
        expect(
          options.path,
          endsWith('/fleet-service/api/v1/vehicles/1/maintenance-plans'),
        );
        return jsonResponse(200, [
          {
            'id': 11,
            'name': 'تبديل إطارات',
            'maintenanceType': 'TIRES',
            'intervalKm': 1500,
            'intervalDays': 365,
            'active': true,
            'due': {
              'status': 'DUE_SOON',
              'remainingKm': 90,
              'remainingDays': 200,
              'nextDueKm': 86500,
              'nextDueDate': '2027-05-30',
            },
          },
          {
            'id': 12,
            'name': 'old',
            'active': false,
            'due': {'status': 'OVERDUE'},
          },
        ]);
      });
      final repository = MaintenanceRepositoryImpl(api: apiFor(adapter));

      final cards = await repository.plansOf(
        const MaintenanceVehicleRef(id: '1', plate: '668-2093'),
      );

      expect(cards, hasLength(1));
      final card = cards.single;
      expect(card.planId, '11');
      expect(card.stage, MaintenanceStage.due);
      expect(card.nextDueKm, 86500);
      expect(
        card.byKm,
        isTrue,
        reason: '94% of the distance vs 45% of the time',
      );
      expect(card.progress, closeTo(0.94, 0.01));
    });

    test('driver licences: only those expiring within the window, with the days left', () async {
      final adapter = FakeHttpAdapter((options, index) {
        expect(options.path, endsWith('/fleet-service/api/v1/drivers'));
        return jsonResponse(200, {
          'content': [
            {'id': 1, 'fullName': 'حسام يوسف', 'licenseExpiry': '2026-11-26'},
            {'id': 2, 'fullName': 'later', 'licenseExpiry': '2027-03-01'},
            {'id': 3, 'fullName': 'expired', 'licenseExpiry': '2026-10-01'},
            {'id': 4, 'fullName': 'none'},
          ],
          'page': 0,
          'size': 100,
          'totalElements': 4,
          'totalPages': 1,
        });
      });
      final repository = MaintenanceRepositoryImpl(api: apiFor(adapter));

      final licences = await repository.expiringDriverLicences(
        today: DateTime(2026, 11, 11),
      );

      expect(licences.map((l) => l.ownerName), ['حسام يوسف']);
      expect(licences.single.daysLeft, 15);
      expect(licences.single.kind, ExpiringKind.driverLicence);
    });
  });

  group('zones geometry', () {
    test('a circle by distance, a polygon by ray casting', () {
      const circle = CircleGeometry(
        center: GeoPoint(latitude: 33.51, longitude: 36.29),
        radiusMeters: 800,
      );
      expect(zoneContains(circle, 33.513, 36.29), isTrue);
      expect(zoneContains(circle, 33.52, 36.29), isFalse);
      const square = PolygonGeometry([
        GeoPoint(latitude: 33.50, longitude: 36.24),
        GeoPoint(latitude: 33.50, longitude: 36.26),
        GeoPoint(latitude: 33.52, longitude: 36.26),
        GeoPoint(latitude: 33.52, longitude: 36.24),
      ]);
      expect(zoneContains(square, 33.51, 36.25), isTrue);
      expect(zoneContains(square, 33.51, 36.29), isFalse);
    });

    test('a zone applies with no assignment, to the vehicle, its group or its company', () {
      expect(zoneAppliesTo(const [], vehicleId: '1'), isTrue);
      const other = GeofenceAssignment(
        id: 'a',
        assignmentType: 'VEHICLE',
        vehicleId: '9',
      );
      expect(zoneAppliesTo(const [other], vehicleId: '1'), isFalse);
      expect(
        zoneAppliesTo(
          const [
            other,
            GeofenceAssignment(
              id: 'b',
              assignmentType: 'VEHICLE_GROUP',
              vehicleGroupId: 'g-1',
            ),
          ],
          vehicleId: '1',
          groupId: 'g-1',
        ),
        isTrue,
      );
      expect(
        zoneAppliesTo(
          const [
            GeofenceAssignment(
              id: 'c',
              assignmentType: 'CUSTOMER',
              customerId: '8',
            ),
          ],
          vehicleId: '1',
          companyId: '7',
        ),
        isFalse,
      );
    });
  });

  group('M21 maintenance', () {
    late AppHarness harness;

    setUp(() {
      harness = AppHarness()..home = FakeHomeRepository(designSnapshot);
      harness.register();
      harness.signIn(managerSession());
    });

    Future<void> open(WidgetTester tester, {Object? arguments}) async {
      AppHarness.phoneScreen(tester);
      await tester.pumpWidget(harness.app(route: routes.home));
      await tester.pumpAndSettle();
      Get.toNamed<void>('/maintenance', arguments: arguments);
      await tester.pumpAndSettle();
    }

    testWidgets(
      'three tabs with full counts, overdue first by lateness, documents within 30 days',
      (tester) async {
        await open(tester);

        expect(find.text('الصيانة والتذكيرات'), findsWidgets);
        expect(find.text('متأخرة'), findsOneWidget);
        final brakes = find.byKey(const Key('maintenance.card.4.p-brakes'));
        final oil = find.byKey(const Key('maintenance.card.5.p-oil'));
        expect(brakes, findsOneWidget);
        expect(
          tester.getTopLeft(brakes).dy,
          lessThan(tester.getTopLeft(oil).dy),
          reason: '9 days of 90 is later than 620 km of 10,000',
        );
        expect(find.text('متأخرة بمقدار 620 كم'), findsOneWidget);
        expect(
          find.text('903-1187 · شاحنة 04 · كانت مستحقة عند 96,000 كم'),
          findsOneWidget,
        );
        expect(find.text('متأخرة منذ 9 أيام'), findsOneWidget);
        expect(find.textContaining('2026-09-20'), findsOneWidget);

        expect(find.text('وثائق قاربت صلاحيتها على الانتهاء'), findsOneWidget);
        expect(find.text('تأمين'), findsOneWidget);
        expect(find.text('7 أيام'), findsOneWidget);
        expect(find.text('رخصة سائق'), findsOneWidget);
        expect(find.textContaining('حسام يوسف'), findsOneWidget);

        await tester.tap(find.byKey(const Key('maintenance.tab.due')));
        await tester.pump();
        expect(find.text('تستحق بعد 90 كم'), findsOneWidget);
        expect(
          find.text('668-2093 · فان 09 · مستحقة عند 86,500 كم'),
          findsOneWidget,
        );
        expect(oil, findsNothing);

        await tester.tap(find.byKey(const Key('maintenance.tab.upcoming')));
        await tester.pump();
        expect(find.text('تستحق بعد 1,400 كم'), findsOneWidget);

        await tester.tap(find.byKey(const Key('maintenance.card.3.p-oil2')));
        await tester.pumpAndSettle();
        expect(currentRoute(), '/vehicle');

        await AppHarness.dispose(tester);
      },
    );

    testWidgets('a reminder opens its tab; an empty tab says so', (
      tester,
    ) async {
      harness.maintenance.plans = {'5': demoPlans()['5']!};
      await open(tester, arguments: MaintenanceStage.due);

      expect(find.text('لا توجد أعمال صيانة مستحقة'), findsOneWidget);

      await AppHarness.dispose(tester);
    });

    testWidgets(
      'a vehicle that cannot be read makes the list partial; none read is an error with retry',
      (tester) async {
        harness.maintenance.failing.add('2');
        await open(tester);
        expect(find.byKey(const Key('maintenance.partial')), findsOneWidget);
        await AppHarness.dispose(tester);
      },
    );

    testWidgets('no plan can be read: error, then retry', (tester) async {
      harness.maintenance.failing.addAll(['1', '2', '3', '4', '5']);
      await open(tester);
      expect(find.text('تعذّر تحميل بيانات الصيانة.'), findsOneWidget);

      harness.maintenance.failing.clear();
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('maintenance.card.5.p-oil')), findsOneWidget);

      await AppHarness.dispose(tester);
    });

    testWidgets('More opens the maintenance screen', (tester) async {
      AppHarness.phoneScreen(tester);
      await tester.pumpWidget(harness.app(route: routes.home));
      await tester.pumpAndSettle();
      await tester.tap(find.text('المزيد'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('الصيانة والتذكيرات'));
      await tester.pumpAndSettle();
      expect(currentRoute(), '/maintenance');

      await AppHarness.dispose(tester);
    });
  });

  group('M11 vehicle zones', () {
    late AppHarness harness;

    setUp(() {
      harness = AppHarness()..home = FakeHomeRepository(designSnapshot);
      harness.register();
      harness.signIn(managerSession());
    });

    Future<void> open(WidgetTester tester, String vehicleId) async {
      AppHarness.phoneScreen(tester);
      await tester.pumpWidget(harness.app(route: routes.home));
      await tester.pumpAndSettle();
      Get.toNamed<void>('/zones', arguments: vehicleId);
      await tester.pumpAndSettle();
    }

    testWidgets(
      'the zones that apply (own, group, all), inside first, with triggers and the last crossings',
      (tester) async {
        await open(tester, '1');

        expect(find.text('فان 09 · المناطق'), findsOneWidget);
        expect(find.text('3 مناطق'), findsOneWidget);
        expect(find.byKey(const Key('zones.row.z4')), findsNothing);
        final inside = tester.getTopLeft(find.byKey(const Key('zones.row.z1')));
        final outside = tester.getTopLeft(
          find.byKey(const Key('zones.row.z2')),
        );
        expect(inside.dy, lessThan(outside.dy));
        expect(find.text('داخل المنطقة'), findsOneWidget);
        expect(find.text('خارج المنطقة'), findsNWidgets(2));
        expect(find.text('دائرة 800 م · تنبيه عند الخروج'), findsOneWidget);
        expect(find.text('مضلّع · دخول وخروج · وفق جدول زمني'), findsOneWidget);
        expect(find.text('مضلّع · بدون قواعد · حرجة'), findsOneWidget);

        expect(find.text('دخل المستودع الرئيسي'), findsOneWidget);
        expect(find.text('خرج من منطقة التوزيع — المزة'), findsOneWidget);
        expect(find.text('دخل منطقة التوزيع — المزة'), findsOneWidget);
        expect(
          find.byKey(const Key('zones.event.old')),
          findsNothing,
          reason: 'only the last 7 days',
        );

        await tester.tap(find.byKey(const Key('zones.row.z2')));
        await tester.pumpAndSettle();
        expect(Get.find<VehicleZonesController>().focused.value, 'z2');

        await AppHarness.dispose(tester);
      },
    );

    testWidgets(
      'an offline vehicle reads «unknown»; unreadable rules leave the triggers out',
      (tester) async {
        harness.geofences.rulesForbidden.add('z1');
        harness.geofences.assignments['z1'] = const [
          GeofenceAssignment(
            id: 'a1',
            assignmentType: 'VEHICLE',
            vehicleId: '4',
          ),
        ];
        await open(tester, '4');

        expect(find.text('غير معروف'), findsNWidgets(3));
        expect(find.text('دائرة 800 م'), findsOneWidget);

        await AppHarness.dispose(tester);
      },
    );

    testWidgets('empty, and an error with retry', (tester) async {
      harness.geofences.zones = const [];
      await open(tester, '1');
      expect(find.text('لا توجد مناطق مرتبطة بهذه المركبة'), findsOneWidget);
      await AppHarness.dispose(tester);
    });

    testWidgets('a failed load shows the error; retry loads', (tester) async {
      harness.geofences.listFailure = const AppFailure(
        kind: FailureKind.server,
        message: 'down',
        statusCode: 500,
      );
      await open(tester, '1');
      expect(find.text('تعذّر تحميل المناطق.'), findsOneWidget);

      harness.geofences.listFailure = null;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('zones.row.z1')), findsOneWidget);

      await AppHarness.dispose(tester);
    });

    testWidgets('M10 opens the zones of the vehicle', (tester) async {
      AppHarness.phoneScreen(tester);
      await tester.pumpWidget(harness.app(route: routes.home));
      await tester.pumpAndSettle();
      Get.toNamed<void>('/vehicle', arguments: '1');
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('المناطق'));
      await tester.tap(find.text('المناطق'));
      await tester.pumpAndSettle();
      expect(currentRoute(), '/zones');
      expect(find.byKey(const Key('zones.row.z1')), findsOneWidget);

      await AppHarness.dispose(tester);
    });
  });
}
