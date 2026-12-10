import 'package:fleet_platform_mobile/app/app_routes.dart';
import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/core/session/session_events.dart';
import 'package:fleet_platform_mobile/features/auth/domain/entities/auth_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../../support/app_harness.dart';

Future<void> _fillAndSubmit(
  WidgetTester tester, {
  String email = 'mazen@sham-transport.sy',
  String password = 'secret-pass',
}) async {
  await tester.enterText(find.byKey(const Key('login.email')), email);
  await tester.enterText(find.byKey(const Key('login.password')), password);
  await tester.tap(find.byKey(const Key('login.submit')));
  await tester.pumpAndSettle();
}

void main() {
  late AppHarness harness;

  Future<void> open(WidgetTester tester) async {
    AppHarness.phoneScreen(tester);
    await tester.pumpWidget(harness.app(route: routes.login));
    await tester.pumpAndSettle();
  }

  setUp(() {
    harness = AppHarness()
      ..home = FakeHomeRepository(designSnapshot)
      ..register();
  });

  testWidgets('default: the form, remember me on, the monitoring number', (
    tester,
  ) async {
    await open(tester);

    expect(find.text('تابع مركباتك وتنبيهاتك من أي مكان.'), findsOneWidget);
    expect(find.text('تذكرني'), findsOneWidget);
    expect(find.text('نسيت كلمة المرور؟'), findsOneWidget);
    expect(find.text('مركز المراقبة 24/7'), findsOneWidget);
    final checkbox = tester.widget<Checkbox>(find.byType(Checkbox));
    expect(checkbox.value, isTrue);

    await AppHarness.dispose(tester);
  });

  testWidgets('an invalid e-mail is caught before any request', (tester) async {
    await open(tester);

    await _fillAndSubmit(tester, email: 'not-an-email');

    expect(find.text('صيغة البريد غير صحيحة'), findsOneWidget);
    expect(harness.authRepository.lastRememberMe, isNull);

    await AppHarness.dispose(tester);
  });

  testWidgets('error: wrong credentials show one message, not which field', (
    tester,
  ) async {
    harness.authRepository.nextFailure = const AppFailure(
      kind: FailureKind.unauthorized,
      message: 'Invalid username or password',
      statusCode: 401,
      code: 'AUTH-001',
    );
    await open(tester);

    await _fillAndSubmit(tester);

    expect(find.text('البريد أو كلمة المرور غير صحيحة.'), findsOneWidget);
    expect(currentRoute(), routes.login);

    await AppHarness.dispose(tester);
  });

  testWidgets('disabled: 403 U403 says the account is disabled', (
    tester,
  ) async {
    harness.authRepository.nextFailure = const AppFailure(
      kind: FailureKind.forbidden,
      message: 'disabled',
      statusCode: 403,
      code: 'U403',
    );
    await open(tester);

    await _fillAndSubmit(tester);

    expect(
      find.text('هذا الحساب معطّل. يُرجى التواصل مع مدير الشركة.'),
      findsOneWidget,
    );

    await AppHarness.dispose(tester);
  });

  testWidgets('locked: 423 U423', (tester) async {
    harness.authRepository.nextFailure = const AppFailure(
      kind: FailureKind.locked,
      message: 'locked',
      statusCode: 423,
      code: 'U423',
    );
    await open(tester);

    await _fillAndSubmit(tester);

    expect(
      find.text(
        'تم قفل الحساب مؤقتاً بعد محاولات تسجيل دخول فاشلة. حاول مرة أخرى بعد قليل.',
      ),
      findsOneWidget,
    );

    await AppHarness.dispose(tester);
  });

  testWidgets('offline: nothing is sent and the offline message shows', (
    tester,
  ) async {
    harness.online = false;
    await open(tester);

    await _fillAndSubmit(tester);

    expect(
      find.text('لا يوجد اتصال بالإنترنت. تأكد من الشبكة وحاول مرة أخرى.'),
      findsOneWidget,
    );
    expect(harness.authRepository.lastRememberMe, isNull);

    await AppHarness.dispose(tester);
  });

  testWidgets('role not allowed: a monitoring agent is sent to the web', (
    tester,
  ) async {
    harness.authRepository.nextSession = const AuthSession(
      user: AppUser(id: 'u9', userType: 'TENANT', roles: {'MONITORING_AGENT'}),
    );
    await open(tester);

    await _fillAndSubmit(tester);

    expect(
      find.text(
        'تطبيق الهاتف مخصص لمدير الشركة ومدير الأسطول فقط. يُرجى استخدام منصة الويب.',
      ),
      findsOneWidget,
    );
    expect(harness.authRepository.signOutCalls, 1);
    expect(currentRoute(), routes.login);

    await AppHarness.dispose(tester);
  });

  testWidgets('success: remember me off is passed on, and home opens', (
    tester,
  ) async {
    harness.authRepository.nextSession = managerSession();
    await open(tester);

    await tester.tap(find.text('تذكرني'));
    await tester.pump();
    await _fillAndSubmit(tester);

    expect(harness.authRepository.lastRememberMe, isFalse);
    expect(currentRoute(), routes.home);
    expect(find.text('مرحباً، مازن'), findsOneWidget);

    await AppHarness.dispose(tester);
  });

  testWidgets('a session ended on the server opens the S14 sheet once', (
    tester,
  ) async {
    await tester.pumpWidget(harness.app(route: routes.splash));
    await tester.pumpAndSettle();
    Get.offAllNamed<void>(
      routes.login,
      arguments: {LoginArgs.sessionEnded: SessionEndReason.revoked},
    );
    await tester.pumpAndSettle();

    expect(find.text('تم تسجيل خروجك من جهاز آخر'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'تسجيل الدخول'));
    await tester.pumpAndSettle();

    expect(find.text('تم تسجيل خروجك من جهاز آخر'), findsNothing);
    expect(find.byKey(const Key('login.email')), findsOneWidget);

    await AppHarness.dispose(tester);
  });
}
