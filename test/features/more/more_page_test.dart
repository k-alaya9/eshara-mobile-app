import 'package:fleet_platform_mobile/features/home/presentation/home_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';

void main() {
  late AppHarness harness;

  setUp(() {
    harness = AppHarness()..home = FakeHomeRepository(designSnapshot);
    harness.register();
    harness.signIn(managerSession());
  });

  Future<void> openMore(WidgetTester tester) async {
    AppHarness.phoneScreen(tester);
    await tester.pumpWidget(harness.app(route: routes.home));
    await tester.pumpAndSettle();
    await tester.tap(find.text('المزيد'));
    await tester.pumpAndSettle();
  }

  testWidgets('the counters of incidents and maintenance are shown', (
    tester,
  ) async {
    await openMore(tester);

    expect(find.text('3 حوادث مفتوحة'), findsOneWidget);
    expect(find.text('حالتا صيانة متأخرتان'), findsOneWidget);
    expect(find.text('مازن الشامي'), findsOneWidget);
    expect(find.text('مدير شركة · نقليات الشام'), findsOneWidget);

    await AppHarness.dispose(tester);
  });

  testWidgets(
    'sign-out asks first (S12), then clears the cache and opens sign-in',
    (tester) async {
      await openMore(tester);
      expect(harness.cache.read(homeCacheKey(managerSession())), isNotNull);

      await tester.tap(find.byKey(const Key('more.logout')));
      await tester.pumpAndSettle();
      expect(find.text('تسجيل الخروج؟'), findsOneWidget);

      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();
      expect(harness.authRepository.signOutCalls, 0);

      await tester.tap(find.byKey(const Key('more.logout')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'تسجيل الخروج'));
      await tester.pumpAndSettle();

      expect(harness.authRepository.signOutCalls, 1);
      expect(harness.cache.entries, isEmpty);
      expect(harness.preferences.lastHomeKey, isNull);
      expect(currentRoute(), routes.login);

      await AppHarness.dispose(tester);
    },
  );
}
