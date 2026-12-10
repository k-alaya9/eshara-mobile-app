import 'dart:async';

import 'package:fleet_platform_mobile/app/app_routes.dart';
import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/features/alerts/presentation/controllers/alerts_feed_controller.dart';
import 'package:fleet_platform_mobile/features/alerts/presentation/pages/vehicle_alerts_page.dart';
import 'package:fleet_platform_mobile/features/shell/presentation/shell_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../../support/app_harness.dart';

/// The alerts of one vehicle: the M10 «التنبيهات» link, the list filtered on that vehicle, the tabs, the read state it
/// shares with the alerts tab, and its empty and error states.
void main() {
  late AppHarness harness;

  setUp(() {
    harness = AppHarness()..home = FakeHomeRepository(designSnapshot);
    harness.register();
    harness.signIn(managerSession());
  });

  Future<void> openHome(WidgetTester tester) async {
    AppHarness.phoneScreen(tester);
    await tester.pumpWidget(harness.app(route: routes.home));
    await tester.pumpAndSettle();
  }

  /// Home → the vehicles tab → vehicle 1 (two alerts in the fake data) → its «التنبيهات» link.
  Future<void> openFromDetails(WidgetTester tester) async {
    await openHome(tester);
    Get.find<ShellController>().select(2);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('vehicle-1')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('details.alerts')));
    await tester.tap(find.byKey(const Key('details.alerts')));
    await tester.pumpAndSettle();
  }

  Finder inPage(Finder finder) =>
      find.descendant(of: find.byType(VehicleAlertsPage), matching: finder);

  testWidgets(
    'the link on M10 opens that vehicle\'s alerts only, from the last 30 days',
    (tester) async {
      await openFromDetails(tester);

      expect(currentRoute(), AppRoutes.vehicleAlerts);
      expect(inPage(find.text('تنبيهات المركبة')), findsOneWidget);
      expect(inPage(find.textContaining('668-2093')), findsWidgets);
      expect(find.byKey(const Key('alert-a1')), findsOneWidget);
      expect(find.byKey(const Key('alert-a4')), findsOneWidget);
      expect(find.byKey(const Key('alert-a2')), findsNothing);
      expect(find.byKey(const Key('alert-a3')), findsNothing);

      final query = harness.alerts.queries.firstWhere(
        (q) => q.vehicleId != null,
      );
      expect(query.vehicleId, '1');
      expect(query.from, isNotNull, reason: 'only the last 30 days are asked');

      await AppHarness.dispose(tester);
    },
  );

  testWidgets('the tabs count the vehicle\'s alerts and filter locally', (
    tester,
  ) async {
    await openFromDetails(tester);

    expect(inPage(find.text('الكل 2')), findsOneWidget);
    expect(inPage(find.text('حرجة 0')), findsOneWidget);
    expect(inPage(find.text('غير مقروءة 2')), findsOneWidget);

    await tester.tap(find.byKey(const Key('vehicleAlerts.tab.critical')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('alert-a1')), findsNothing);
    expect(
      inPage(
        find.text('لا توجد تنبيهات لهذه المركبة خلال الأيام الثلاثين الماضية'),
      ),
      findsOneWidget,
    );

    await AppHarness.dispose(tester);
  });

  testWidgets(
    'opening an alert marks it read here and in the alerts tab, and goes to M15',
    (tester) async {
      await openFromDetails(tester);
      final feed = Get.find<AlertsFeedController>();
      expect(feed.isUnread(harness.alerts.alerts.first), isTrue);

      await tester.tap(find.byKey(const Key('alert-a1')));
      await tester.pumpAndSettle();
      expect(currentRoute(), AppRoutes.alertDetails);

      Get.back<void>();
      await tester.pumpAndSettle();

      expect(currentRoute(), AppRoutes.vehicleAlerts);
      expect(feed.isUnread(harness.alerts.alerts.first), isFalse);
      expect(inPage(find.text('غير مقروءة 1')), findsOneWidget);
      expect(find.byKey(const Key('unread-a1')), findsNothing);
      expect(find.byKey(const Key('unread-a4')), findsOneWidget);

      await AppHarness.dispose(tester);
    },
  );

  testWidgets('a vehicle with no alerts says so', (tester) async {
    await openHome(tester);

    unawaited(Get.toNamed<void>(AppRoutes.vehicleAlerts, arguments: '4'));
    await tester.pumpAndSettle();

    expect(
      inPage(
        find.text('لا توجد تنبيهات لهذه المركبة خلال الأيام الثلاثين الماضية'),
      ),
      findsOneWidget,
    );
    expect(harness.alerts.queries.any((q) => q.vehicleId == '4'), isTrue);

    await AppHarness.dispose(tester);
  });

  testWidgets('a failed read shows the error and a retry that loads the list', (
    tester,
  ) async {
    await openHome(tester);
    harness.alerts.failure = const AppFailure(
      kind: FailureKind.server,
      message: 'boom',
      statusCode: 500,
    );

    unawaited(Get.toNamed<void>(AppRoutes.vehicleAlerts, arguments: '1'));
    await tester.pumpAndSettle();

    expect(inPage(find.text('تعذّر جلب التنبيهات.')), findsOneWidget);
    expect(find.byKey(const Key('alert-a1')), findsNothing);

    harness.alerts.failure = null;
    await tester.tap(inPage(find.byType(OutlinedButton)));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('alert-a1')), findsOneWidget);

    await AppHarness.dispose(tester);
  });
}
