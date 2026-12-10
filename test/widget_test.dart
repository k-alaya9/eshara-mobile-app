// The app's start, end to end with in-memory services: splash → welcome → sign-in.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_harness.dart';

void main() {
  testWidgets(
    'first launch without a session: splash, then the welcome slides, then sign-in',
    (tester) async {
      final harness = AppHarness(welcomeSeen: false)..register();

      await tester.pumpWidget(harness.app(route: routes.splash));
      await tester.pumpAndSettle();

      expect(currentRoute(), routes.welcome);
      expect(find.text('تابع أسطولك لحظة بلحظة'), findsOneWidget);

      await tester.tap(find.text('تخطي'));
      await tester.pumpAndSettle();

      expect(currentRoute(), routes.login);
      expect(find.text('تسجيل الدخول'), findsWidgets);
      expect(harness.preferences.welcomeSeen, isTrue);

      await AppHarness.dispose(tester);
    },
  );

  testWidgets('the language switch flips the app to English, left to right', (
    tester,
  ) async {
    final harness = AppHarness()..register();

    await tester.pumpWidget(harness.app(route: routes.login));
    await tester.pumpAndSettle();
    expect(
      Directionality.of(tester.element(find.byKey(const Key('login.email')))),
      TextDirection.rtl,
    );

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsWidgets);
    expect(
      Directionality.of(tester.element(find.byKey(const Key('login.email')))),
      TextDirection.ltr,
    );
    expect(harness.preferences.languageCode, 'en');

    await AppHarness.dispose(tester);
  });
}
