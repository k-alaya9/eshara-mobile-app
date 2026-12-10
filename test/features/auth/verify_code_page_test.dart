import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/features/auth/domain/entities/auth_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';

const _admin = AuthSession(
  user: AppUser(
    id: 'u1',
    companyId: '7',
    userType: 'TENANT',
    roles: {'COMPANY_ADMIN'},
  ),
  profile: UserProfile(firstName: 'مازن'),
);

void main() {
  late AppHarness harness;

  setUp(() {
    harness = AppHarness()..home = FakeHomeRepository(designSnapshot);
    harness.register();
    harness.authRepository
      ..nextSession = _admin
      ..expectedCode = '482913';
  });

  Future<void> signInToCodeStep(WidgetTester tester) async {
    AppHarness.phoneScreen(tester);
    await tester.pumpWidget(harness.app(route: routes.login));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('login.email')),
      'mazen@sham-transport.sy',
    );
    await tester.enterText(find.byKey(const Key('login.password')), 'secret');
    await tester.tap(find.byKey(const Key('login.submit')));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'a company admin gets the code step after the password, with the expiry and the resend wait',
    (tester) async {
      await signInToCodeStep(tester);

      expect(currentRoute(), '/login/verify');
      expect(find.text('رمز التحقق'), findsOneWidget);
      expect(find.textContaining('mazen@sham-transport.sy'), findsOneWidget);
      expect(find.textContaining('تنتهي صلاحية الرمز بعد'), findsOneWidget);
      expect(find.text('إعادة الإرسال بعد 1:00'), findsOneWidget);
      expect(harness.authRepository.codesReceived, [null]);

      await AppHarness.dispose(tester);
    },
  );

  testWidgets('a wrong code stays on the step with its message', (
    tester,
  ) async {
    await signInToCodeStep(tester);

    await tester.enterText(find.byKey(const Key('verify.code')), '000000');
    await tester.pumpAndSettle();

    expect(
      find.text(
        'الرمز غير صحيح أو منتهي الصلاحية أو سبق استخدامه. حاول مرة أخرى أو اطلب رمزاً جديداً.',
      ),
      findsOneWidget,
    );
    expect(currentRoute(), '/login/verify');

    await AppHarness.dispose(tester);
  });

  testWidgets(
    'the right code signs in with the same e-mail and password and opens home',
    (tester) async {
      await signInToCodeStep(tester);

      await tester.enterText(find.byKey(const Key('verify.code')), '482913');
      await tester.pumpAndSettle();

      expect(harness.authRepository.codesReceived, [null, '482913']);
      expect(currentRoute(), routes.home);

      await AppHarness.dispose(tester);
    },
  );

  testWidgets('a new code may be asked for after 60 s', (tester) async {
    await signInToCodeStep(tester);

    await tester.pump(const Duration(seconds: 61));
    expect(find.text('إرسال رمز جديد'), findsOneWidget);
    await tester.tap(find.byKey(const Key('verify.resend')));
    await tester.pumpAndSettle();

    expect(harness.authRepository.codesReceived, [null, null]);
    expect(find.text('إعادة الإرسال بعد 1:00'), findsOneWidget);

    await AppHarness.dispose(tester);
  });

  testWidgets('too many codes (429 AUTH-022) is shown on the step', (
    tester,
  ) async {
    await signInToCodeStep(tester);
    harness.authRepository.nextFailure = const AppFailure(
      kind: FailureKind.rateLimited,
      message: 'limit',
      statusCode: 429,
      code: 'AUTH-022',
    );

    await tester.enterText(find.byKey(const Key('verify.code')), '482913');
    await tester.pumpAndSettle();

    expect(
      find.text(
        'لقد طلبت عدداً كبيراً من الرموز خلال ساعة واحدة. حاول مرة أخرى بعد قليل.',
      ),
      findsOneWidget,
    );

    await AppHarness.dispose(tester);
  });

  testWidgets('back returns to the form with the e-mail kept', (tester) async {
    await signInToCodeStep(tester);

    await tester.tap(find.text('العودة إلى بيانات تسجيل الدخول'));
    await tester.pumpAndSettle();

    expect(currentRoute(), routes.login);
    expect(find.text('mazen@sham-transport.sy'), findsOneWidget);

    await AppHarness.dispose(tester);
  });
}
