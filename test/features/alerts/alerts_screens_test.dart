import 'package:fleet_platform_mobile/features/alerts/domain/entities/alert.dart';
import 'package:fleet_platform_mobile/features/alerts/presentation/controllers/alerts_feed_controller.dart';
import 'package:fleet_platform_mobile/features/alerts/presentation/pages/alerts_page.dart';
import 'package:fleet_platform_mobile/features/shell/presentation/shell_page.dart';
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

  Future<void> openAlerts(WidgetTester tester) async {
    AppHarness.phoneScreen(tester);
    await tester.pumpWidget(harness.app(route: routes.home));
    await tester.pumpAndSettle();
    Get.find<ShellController>().select(ShellController.alertsTab);
    await tester.pumpAndSettle();
  }

  Finder inAlerts(Finder finder) =>
      find.descendant(of: find.byType(AlertsPage), matching: finder);

  testWidgets(
    'M14: grouped by day, with the counts of each tab and the unread dots',
    (tester) async {
      await openAlerts(tester);

      expect(inAlerts(find.text('اليوم')), findsOneWidget);
      expect(inAlerts(find.text('أمس')), findsOneWidget);
      expect(find.text('الكل 4'), findsOneWidget);
      expect(find.text('حرجة 1'), findsOneWidget);
      expect(find.text('غير مقروءة 4'), findsOneWidget);
      expect(inAlerts(find.text('دخول منطقة ممنوعة')), findsOneWidget);
      expect(find.text('تجاوز السرعة 118 كم/س ×2'), findsOneWidget);
      expect(find.byKey(const Key('unread-a1')), findsOneWidget);
      expect(inAlerts(find.text('668-2093')), findsWidgets);
      expect(inAlerts(find.text('· مرتبط بحادث')), findsOneWidget);
      expect(inAlerts(find.text('· تم الحل')), findsOneWidget);
      expect(
        harness.alerts.queries.first.from,
        isNotNull,
        reason: 'only the last 30 days are asked for',
      );

      await AppHarness.dispose(tester);
    },
  );

  testWidgets('the critical tab filters locally', (tester) async {
    await openAlerts(tester);

    await tester.tap(find.byKey(const Key('alerts.tab.critical')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('alert-a2')), findsOneWidget);
    expect(find.byKey(const Key('alert-a1')), findsNothing);

    await AppHarness.dispose(tester);
  });

  testWidgets(
    'M15: opening an alert shows its facts and incident, and marks it read',
    (tester) async {
      await openAlerts(tester);

      await tester.tap(find.byKey(const Key('alert-a1')));
      await tester.pumpAndSettle();

      expect(currentRoute(), '/alert');
      expect(find.text('دخول منطقة ممنوعة'), findsOneWidget);
      expect(find.text('668-2093 · فان 09'), findsOneWidget);
      expect(
        find.text('نور الدين'),
        findsOneWidget,
        reason: 'the alert driver is still the vehicle driver',
      );
      expect(find.text('62 كم/س'), findsOneWidget);
      expect(find.text('×1'), findsOneWidget);
      expect(find.byKey(const Key('alert.incident')), findsOneWidget);

      await tester.tap(find.byTooltip('رجوع'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('unread-a1')), findsNothing);
      expect(find.text('غير مقروءة 3'), findsOneWidget);

      await AppHarness.dispose(tester);
    },
  );

  testWidgets('mark all as read empties the unread tab and the badge', (
    tester,
  ) async {
    await openAlerts(tester);

    await tester.tap(find.byKey(const Key('alerts.markAll')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('alerts.tab.unread')));
    await tester.pumpAndSettle();

    expect(find.text('تمت قراءة جميع التنبيهات'), findsOneWidget);
    expect(Get.find<AlertsFeedController>().unreadCount, 0);

    await AppHarness.dispose(tester);
  });

  testWidgets('a new alert arriving while the tab is open is added on top', (
    tester,
  ) async {
    await openAlerts(tester);

    harness.alerts.alerts = [
      AlertOccurrence(
        id: 'a9',
        code: 'SPEEDING',
        status: AlertStatus.open,
        statusRaw: 'OPEN',
        severity: 'HIGH',
        vehicleId: '3',
        detectedAt: DateTime.now().toUtc(),
        measuredValue: 97,
      ),
      ...harness.alerts.alerts,
    ];
    await tester.pump(const Duration(seconds: 16));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('alert-a9')), findsOneWidget);
    expect(Get.find<AlertsFeedController>().freshIds, contains('a9'));
    expect(find.text('الكل 5'), findsOneWidget);

    await AppHarness.dispose(tester);
  });

  testWidgets('an alert of another company (404) is not available', (
    tester,
  ) async {
    await openAlerts(tester);
    Get.toNamed<void>('/alert', arguments: 'missing');
    await tester.pumpAndSettle();

    expect(find.text('التنبيه غير متاح'), findsOneWidget);

    await AppHarness.dispose(tester);
  });
}
