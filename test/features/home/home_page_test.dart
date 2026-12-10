import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/features/home/domain/home_snapshot.dart';
import 'package:fleet_platform_mobile/features/home/presentation/home_controller.dart';
import 'package:fleet_platform_mobile/features/home/presentation/home_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../../support/app_harness.dart';

/// The home's own vertical list (the shell keeps the other tabs, and the home has a horizontal row).
final _homeList = find
    .descendant(of: find.byType(HomePage), matching: find.byType(Scrollable))
    .first;

void main() {
  late AppHarness harness;

  Future<void> openHome(WidgetTester tester) async {
    AppHarness.phoneScreen(tester);
    await tester.pumpWidget(harness.app(route: routes.home));
    await tester.pumpAndSettle();
  }

  setUp(() {
    harness = AppHarness()..home = FakeHomeRepository(designSnapshot);
    harness.register();
    harness.signIn(managerSession());
  });

  testWidgets('data: greeting, theft strip, counters, alerts and attention', (
    tester,
  ) async {
    await openHome(tester);

    expect(find.text('مرحباً، مازن'), findsOneWidget);
    expect(find.text('نقليات الشام'), findsOneWidget);
    expect(find.text('وضع السرقة نشط'), findsOneWidget);
    expect(find.text('الحادث: تم التصعيد'), findsOneWidget);
    // All = 19 + 8 + 3 + 5 + 2 + 1; the stolen vehicle is counted under alarm (2 + 1).
    expect(find.text('38'), findsOneWidget);
    expect(find.text('19'), findsOneWidget);
    expect(find.text('3'), findsWidgets);
    expect(find.text('دخول منطقة ممنوعة'), findsOneWidget);
    expect(find.text('668-2093 · عالية'), findsOneWidget);
    expect(find.text('تغيير زيت — شاحنة 04'), findsOneWidget);
    expect(find.text('متأخرة بمقدار 620 كم'), findsOneWidget);
    expect(find.text('تأمين فان 09'), findsOneWidget);
    expect(find.text('7 أيام'), findsOneWidget);
    // The unread alerts (four in the fake feed): the alerts tab badge and the pulse tile.
    expect(find.text('4'), findsNWidgets(2));
    expect(find.byKey(const Key('home.status.moving')), findsOneWidget);
    expect(find.text('19 مركبة تتحرك الآن'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('home.contactMonitoring')),
      300,
      scrollable: _homeList,
    );
    expect(find.text('مركز المراقبة 24/7'), findsOneWidget);

    await AppHarness.dispose(tester);
  });

  testWidgets('all clear: no alerts and nothing due replaces both lists', (
    tester,
  ) async {
    harness.home!.next = () => const HomeSnapshot(
      firstName: 'مازن',
      counts: {VehicleLiveStatus.moving: 4},
    );
    await openHome(tester);

    expect(find.byKey(const Key('home.allClear')), findsOneWidget);
    expect(find.text('كل شيء على ما يرام'), findsOneWidget);
    expect(find.text('آخر التنبيهات المهمة'), findsNothing);
    expect(find.byKey(const Key('home.incidentBanner')), findsNothing);

    await AppHarness.dispose(tester);
  });

  testWidgets(
    'offline: the cached home shows at once, with the last update time',
    (tester) async {
      final session = managerSession();
      final savedAt = DateTime.now().subtract(const Duration(minutes: 5));
      await harness.cache.write(
        homeCacheKey(session),
        designSnapshot().toJson(),
        savedAt,
      );
      harness.online = false;
      harness.home!.next = () =>
          throw const AppFailure(kind: FailureKind.network, message: 'offline');

      await openHome(tester);

      expect(find.textContaining('لا يوجد اتصال — آخر تحديث'), findsOneWidget);
      expect(find.text('نقليات الشام'), findsOneWidget);

      await AppHarness.dispose(tester);
    },
  );

  testWidgets('cached data older than a day is flagged as old', (tester) async {
    await harness.cache.write(
      homeCacheKey(managerSession()),
      designSnapshot().toJson(),
      DateTime.now().subtract(const Duration(hours: 30)),
    );
    harness.home!.next = () => throw const AppFailure(
      kind: FailureKind.server,
      message: 'down',
      statusCode: 500,
    );

    await openHome(tester);

    expect(find.textContaining('البيانات قديمة'), findsOneWidget);
    expect(
      find.text('تعذّر تحديث البيانات. نعرض أحدث البيانات المحفوظة.'),
      findsOneWidget,
    );

    await AppHarness.dispose(tester);
  });

  testWidgets('error without cache: the error state with a retry', (
    tester,
  ) async {
    harness.home!.next = () => throw const AppFailure(
      kind: FailureKind.server,
      message: 'down',
      statusCode: 500,
    );
    await openHome(tester);

    expect(find.text('تعذّر جلب البيانات.'), findsOneWidget);
    harness.home!.next = designSnapshot;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();

    expect(find.text('وضع السرقة نشط'), findsOneWidget);

    await AppHarness.dispose(tester);
  });

  testWidgets(
    'a successful load is cached for this user and company, and polling skips the slow sections',
    (tester) async {
      await openHome(tester);

      final key = homeCacheKey(managerSession());
      expect(harness.cache.read(key), isNotNull);
      expect(harness.preferences.lastHomeKey, key);
      expect(harness.home!.fullCalls, [true]);

      await tester.pump(const Duration(seconds: 10));
      await tester.pump();
      expect(harness.home!.fullCalls, [true, false]);
      expect(Get.find<HomeController>().snapshot.value?.openAlerts, 4);

      await AppHarness.dispose(tester);
    },
  );

  testWidgets('the monitoring button opens the number sheet', (tester) async {
    await openHome(tester);

    await tester.scrollUntilVisible(
      find.byKey(const Key('home.contactMonitoring')),
      300,
      scrollable: _homeList,
    );
    await tester.ensureVisible(find.byKey(const Key('home.contactMonitoring')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home.contactMonitoring')));
    await tester.pumpAndSettle();

    // No MONITORING_PHONE in the test build: the sheet says so instead of dialling.
    expect(
      find.text('رقم مركز المراقبة غير متوفر في هذا الإصدار.'),
      findsOneWidget,
    );

    await AppHarness.dispose(tester);
  });
}
