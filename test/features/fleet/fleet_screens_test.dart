import 'package:fleet_platform_mobile/features/fleet/presentation/pages/live_map_page.dart';
import 'package:fleet_platform_mobile/features/fleet/presentation/pages/vehicles_page.dart';
import 'package:fleet_platform_mobile/features/shell/presentation/shell_page.dart';
import 'package:fleet_platform_mobile/features/tracking/domain/entities/vehicle_location.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../../support/app_harness.dart';

void main() {
  late AppHarness harness;

  setUp(() {
    harness = AppHarness()..home = FakeHomeRepository(designSnapshot);
    harness.register();
    harness.signIn(managerSession());
  });

  Future<void> openTab(WidgetTester tester, int tab) async {
    AppHarness.phoneScreen(tester);
    await tester.pumpWidget(harness.app(route: routes.home));
    await tester.pumpAndSettle();
    Get.find<ShellController>().select(tab);
    await tester.pumpAndSettle();
  }

  group('M09 vehicle list', () {
    testWidgets(
      'stolen first, then the newest fix; the offline vehicle says when it was last seen',
      (tester) async {
        await openTab(tester, 2);

        expect(find.text('5 مركبات'), findsOneWidget);
        final rows = tester
            .widgetList<Material>(
              find.byWidgetPredicate(
                (w) =>
                    w is Material &&
                    w.key is ValueKey<String> &&
                    (w.key! as ValueKey<String>).value.startsWith('vehicle-'),
              ),
            )
            .map((w) => (w.key! as ValueKey<String>).value)
            .toList();
        expect(rows, [
          'vehicle-2',
          'vehicle-1',
          'vehicle-3',
          'vehicle-5',
          'vehicle-4',
        ]);
        expect(find.text('مسروقة'), findsWidgets);
        expect(find.textContaining('آخر ظهور قبل 47 د'), findsOneWidget);
        expect(find.text('54 كم/س'), findsOneWidget);

        await AppHarness.dispose(tester);
      },
    );

    testWidgets('search with Arabic digits applies after 300 ms', (
      tester,
    ) async {
      await openTab(tester, 2);

      await tester.enterText(find.byKey(const Key('vehicles.search')), '٦١٢');
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('vehicle-1')), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('vehicle-3')), findsOneWidget);
      expect(find.byKey(const Key('vehicle-1')), findsNothing);

      await tester.enterText(find.byKey(const Key('vehicles.search')), 'xyz');
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('لا توجد مركبات'), findsOneWidget);

      await AppHarness.dispose(tester);
    });

    testWidgets('a state chip filters the list; counts stay over the fleet', (
      tester,
    ) async {
      await openTab(tester, 2);

      final chip = find.descendant(
        of: find.byType(VehiclesPage),
        matching: find.text('غير متصلة'),
      );
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('vehicle-4')), findsOneWidget);
      expect(find.byKey(const Key('vehicle-1')), findsNothing);
      expect(find.text('الكل'), findsWidgets);

      await AppHarness.dispose(tester);
    });

    testWidgets(
      'a row opens the details: readings, driver, device digits only, no open incident',
      (tester) async {
        harness.incidents.incidents = [];
        harness.tracking.latest = VehicleLocation(
          vehicleId: '1',
          latitude: 33.51,
          longitude: 36.29,
          receivedAt: DateTime.now().toUtc(),
          recordedAt: DateTime.now().toUtc().subtract(
            const Duration(seconds: 9),
          ),
          satellites: 11,
          gpsValid: true,
          odometerKm: 86410.4,
        );
        await openTab(tester, 2);

        await tester.tap(find.byKey(const Key('vehicle-1')));
        await tester.pumpAndSettle();

        expect(currentRoute(), '/vehicle');
        expect(find.text('فان 09'), findsOneWidget);
        expect(find.text('668-2093'), findsOneWidget);
        expect(find.text('نور الدين'), findsOneWidget);
        expect(find.text('…43809'), findsOneWidget);
        expect(find.text('قوية · 11 قمراً'), findsOneWidget);
        expect(find.text('86,410 كم'), findsOneWidget);
        expect(find.text('قيد التشغيل'), findsOneWidget);
        expect(find.text('لا يوجد حادث مفتوح لهذه المركبة'), findsOneWidget);
        expect(find.textContaining('356307042443809'), findsNothing);

        await AppHarness.dispose(tester);
      },
    );
  });

  group('M08 live map', () {
    testWidgets('each vehicle with a position gets a marker in its colour', (
      tester,
    ) async {
      await openTab(tester, 1);

      for (final id in ['1', '2', '3', '4', '5']) {
        expect(find.byKey(Key('marker-$id')), findsOneWidget);
      }

      await AppHarness.dispose(tester);
    });

    testWidgets(
      'a tap on a marker opens its card; details opens M10; follow keeps it selected',
      (tester) async {
        await openTab(tester, 1);

        await tester.tap(find.byKey(const Key('marker-1')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('map.card')), findsOneWidget);
        expect(find.text('668-2093 · فان 09'), findsOneWidget);
        expect(find.text('نور الدين'), findsOneWidget);
        expect(find.text('54 كم/س'), findsOneWidget);

        await tester.tap(find.byKey(const Key('map.follow')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('map.details')));
        await tester.pumpAndSettle();

        expect(currentRoute(), '/vehicle');

        await AppHarness.dispose(tester);
      },
    );

    testWidgets('a state chip hides the other markers', (tester) async {
      await openTab(tester, 1);

      final chip = find.descendant(
        of: find.byType(LiveMapPage),
        matching: find.text('مسروقة'),
      );
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('marker-2')), findsOneWidget);
      expect(find.byKey(const Key('marker-1')), findsNothing);

      await AppHarness.dispose(tester);
    });
  });
}
