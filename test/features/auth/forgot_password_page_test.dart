import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../../support/app_harness.dart';

void main() {
  late AppHarness harness;

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(harness.app(route: routes.login));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('login.email')),
      'mazen@sham-transport.sy',
    );
    await tester.tap(find.text('نسيت كلمة المرور؟'));
    await tester.pumpAndSettle();
  }

  setUp(() => harness = AppHarness()..register());

  testWidgets(
    'the e-mail typed on sign-in is carried over, and a code is requested',
    (tester) async {
      await open(tester);

      expect(currentRoute(), routes.forgot);
      expect(find.text('mazen@sham-transport.sy'), findsOneWidget);

      await tester.tap(find.byKey(const Key('forgot.send')));
      await tester.pump();

      expect(harness.authRepository.resetRequests, ['mazen@sham-transport.sy']);
      expect(find.text('تحقق من بريدك الإلكتروني'), findsOneWidget);
      expect(find.text('إعادة الإرسال بعد 1:00'), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));
      expect(find.text('إعادة الإرسال بعد 0:58'), findsOneWidget);

      await AppHarness.dispose(tester);
    },
  );

  testWidgets('an invalid e-mail is caught before any request', (tester) async {
    await open(tester);
    await tester.enterText(find.byKey(const Key('forgot.email')), 'nope');
    await tester.tap(find.byKey(const Key('forgot.send')));
    await tester.pump();

    expect(find.text('صيغة البريد غير صحيحة'), findsOneWidget);
    expect(harness.authRepository.resetRequests, isEmpty);

    await AppHarness.dispose(tester);
  });

  testWidgets('rate limited: too many codes', (tester) async {
    harness.authRepository.resetFailure = const AppFailure(
      kind: FailureKind.rateLimited,
      message: 'slow down',
      statusCode: 429,
      code: 'GRL000',
    );
    await open(tester);
    await tester.tap(find.byKey(const Key('forgot.send')));
    await tester.pump();

    expect(
      find.text('لقد طلبت عدداً كبيراً من الرموز. حاول مرة أخرى بعد قليل.'),
      findsOneWidget,
    );

    await AppHarness.dispose(tester);
  });

  testWidgets(
    'the reset form checks the code and passwords, then returns to sign-in with a confirmation',
    (tester) async {
      await open(tester);
      await tester.tap(find.byKey(const Key('forgot.send')));
      await tester.pump();

      await tester.enterText(find.byKey(const Key('forgot.code')), '12');
      await tester.enterText(find.byKey(const Key('forgot.password')), 'short');
      await tester.tap(find.byKey(const Key('forgot.reset')));
      await tester.pump();
      expect(find.text('يجب أن يتكوّن الرمز من 6 أرقام.'), findsOneWidget);
      expect(
        find.text('يجب أن يتراوح طول كلمة المرور بين 8 و64 حرفاً.'),
        findsOneWidget,
      );
      expect(harness.authRepository.lastReset, isNull);

      await tester.enterText(find.byKey(const Key('forgot.code')), '123456');
      await tester.enterText(
        find.byKey(const Key('forgot.password')),
        'a-new-password',
      );
      await tester.enterText(
        find.byKey(const Key('forgot.confirm')),
        'a-new-password',
      );
      await tester.tap(find.byKey(const Key('forgot.reset')));
      await tester.pumpAndSettle();

      expect(harness.authRepository.lastReset?.code, '123456');
      expect(
        harness.authRepository.lastReset?.loginValue,
        'mazen@sham-transport.sy',
      );
      expect(Get.currentRoute, routes.login);
      expect(
        find.text('تم تغيير كلمة المرور. ادخل بكلمة المرور الجديدة.'),
        findsOneWidget,
      );

      await AppHarness.dispose(tester);
    },
  );
}
