import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/core/localization/locale_controller.dart';
import 'package:fleet_platform_mobile/features/account/domain/account_rules.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../../support/app_harness.dart';

void main() {
  group('account rules', () {
    test('phones: local Syrian forms become E.164 and are shown locally', () {
      expect((parsePhone('0933 507 112') as ValidPhone).e164, '+963933507112');
      expect(
        (parsePhone('00963933507112') as ValidPhone).e164,
        '+963933507112',
      );
      expect(
        (parsePhone('+44 20 7946 0958') as ValidPhone).e164,
        '+442079460958',
      );
      expect((parsePhone('  ') as ValidPhone).e164, isNull);
      expect(parsePhone('933507112'), isA<InvalidPhone>());
      expect(parsePhone('abc'), isA<InvalidPhone>());
      expect(formatLocalPhone('+963933507112'), '0933 507 112');
      expect(formatLocalPhone('+963112247788'), '011 224 7788');
      expect(formatLocalPhone('+442079460958'), '+442079460958');
    });

    test('passwords: 12+, both cases, a digit and a symbol', () {
      expect(PasswordCheck('Short1!').valid, isFalse);
      expect(PasswordCheck('alllowercase12!').valid, isFalse);
      expect(PasswordCheck('NoDigitsHere!!').valid, isFalse);
      expect(PasswordCheck('NoSymbols12345').valid, isFalse);
      expect(PasswordCheck('Good-Password-2026').valid, isTrue);
    });

    test('names: 2 to 60 characters, first word then the rest', () {
      expect(splitName('م'), isNull);
      expect(splitName('  مازن   الشامي  '), (first: 'مازن', last: 'الشامي'));
      expect(splitName('مازن'), (first: 'مازن', last: ''));
      expect(splitName('a' * 61), isNull);
    });
  });

  group('M22 / M23 / M24 / M26 / M27', () {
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

    testWidgets(
      'M23 shows the details, edits the name and phone, and saves them in E.164',
      (tester) async {
        await openMore(tester);
        await tester.tap(find.byKey(const Key('more.profile')));
        await tester.pumpAndSettle();

        expect(currentRoute(), '/profile');
        expect(find.text('مازن الشامي'), findsWidgets);
        expect(find.text('0955 310 804'), findsOneWidget);
        expect(find.text('mazen@example.com'), findsOneWidget);
        expect(find.text('نقليات الشام'), findsOneWidget);
        expect(find.text('مدير شركة'), findsOneWidget);
        expect(find.text('مدير شركة · نقليات الشام'), findsOneWidget);

        await tester.tap(find.byKey(const Key('profile.edit')));
        await tester.pump();
        await tester.enterText(find.byKey(const Key('profile.name')), 'م');
        await tester.enterText(find.byKey(const Key('profile.phone')), '12');
        await tester.tap(find.byKey(const Key('profile.save')));
        await tester.pump();
        expect(
          find.text('يجب أن يتراوح طول الاسم بين حرفين و60 حرفاً'),
          findsOneWidget,
        );
        expect(
          find.text('رقم الهاتف غير صحيح. مثال: 0933 507 112'),
          findsOneWidget,
        );
        expect(harness.authRepository.profileUpdates, isEmpty);

        await tester.enterText(
          find.byKey(const Key('profile.name')),
          'مازن عبد الله الشامي',
        );
        await tester.enterText(
          find.byKey(const Key('profile.phone')),
          '0933 507 112',
        );
        await tester.tap(find.byKey(const Key('profile.save')));
        await tester.pumpAndSettle();

        final saved = harness.authRepository.profileUpdates.single;
        expect(saved.firstName, 'مازن');
        expect(saved.lastName, 'عبد الله الشامي');
        expect(saved.phone, '+963933507112');
        expect(find.text('تم حفظ الملف الشخصي'), findsOneWidget);
        expect(find.text('0933 507 112'), findsOneWidget);
        expect(find.text('مازن عبد الله الشامي'), findsWidgets);

        await AppHarness.dispose(tester);
      },
    );

    testWidgets('M23 offline: the strip shows and editing is locked', (
      tester,
    ) async {
      await openMore(tester);
      harness.online = false;
      await tester.tap(find.byKey(const Key('more.profile')));
      await tester.pumpAndSettle();

      expect(find.text('يتطلب التعديل الاتصال بالإنترنت.'), findsOneWidget);
      expect(
        tester
            .widget<TextButton>(find.byKey(const Key('profile.edit')))
            .onPressed,
        isNull,
      );

      await AppHarness.dispose(tester);
    });

    testWidgets('M23 says when a save fails', (tester) async {
      harness.authRepository.updateFailure = const AppFailure(
        kind: FailureKind.server,
        message: 'down',
        statusCode: 500,
      );
      await openMore(tester);
      await tester.tap(find.byKey(const Key('more.profile')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('profile.edit')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('profile.save')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('profile.issue')), findsOneWidget);
      expect(find.byKey(const Key('profile.name')), findsOneWidget);

      await AppHarness.dispose(tester);
    });

    testWidgets(
      'M24 switches the language at once; the three appearances and the notification settings are offered',
      (tester) async {
        await openMore(tester);
        await tester.tap(find.byKey(const Key('more.settings')));
        await tester.pumpAndSettle();

        expect(currentRoute(), '/settings');
        for (final mode in ['light', 'dark', 'system']) {
          expect(find.byKey(Key('settings.theme.$mode')), findsOneWidget);
        }
        expect(
          tester
              .widget<ListTile>(find.byKey(const Key('settings.notifications')))
              .enabled,
          isTrue,
        );

        await tester.tap(find.byKey(const Key('settings.language.en')));
        await tester.pumpAndSettle();
        expect(Get.find<LocaleController>().isArabic, isFalse);
        expect(harness.preferences.languageCode, 'en');
        expect(find.text('Settings'), findsOneWidget);
        expect(
          Directionality.of(tester.element(find.text('Settings'))),
          TextDirection.ltr,
        );

        await tester.tap(find.byKey(const Key('settings.language.ar')));
        await tester.pumpAndSettle();
        expect(find.text('الإعدادات'), findsOneWidget);

        await AppHarness.dispose(tester);
      },
    );

    testWidgets(
      'M26 checks the rules, maps the server answers, and changes the password',
      (tester) async {
        await openMore(tester);
        await tester.tap(find.byKey(const Key('more.settings')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('settings.security')));
        await tester.pumpAndSettle();
        expect(currentRoute(), '/settings/security');

        await tester.enterText(find.byKey(const Key('security.next')), 'short');
        await tester.tap(find.byKey(const Key('security.submit')));
        await tester.pump();
        expect(find.text('اكتب كلمة المرور الحالية'), findsOneWidget);
        expect(
          find.text('كلمة المرور لا تستوفي الشروط المطلوبة'),
          findsOneWidget,
        );
        expect(harness.authRepository.passwordChanges, isEmpty);

        harness.authRepository.passwordFailure = const AppFailure(
          kind: FailureKind.validation,
          message: 'wrong',
          statusCode: 400,
          code: 'AUTH-017',
        );
        await tester.enterText(
          find.byKey(const Key('security.current')),
          'Old-Password-1',
        );
        await tester.enterText(
          find.byKey(const Key('security.next')),
          'New-Password-2026',
        );
        await tester.enterText(
          find.byKey(const Key('security.confirm')),
          'New-Password-2026',
        );
        await tester.tap(find.byKey(const Key('security.submit')));
        await tester.pumpAndSettle();
        expect(find.text('كلمة المرور الحالية غير صحيحة'), findsOneWidget);

        harness.authRepository.passwordFailure = null;
        await tester.enterText(
          find.byKey(const Key('security.current')),
          'Old-Password-1',
        );
        await tester.tap(find.byKey(const Key('security.submit')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('security.done')), findsOneWidget);
        final change = harness.authRepository.passwordChanges.last;
        expect(change.current, 'Old-Password-1');
        expect(change.next, 'New-Password-2026');
        expect(harness.authRepository.passwordChanges, hasLength(2));

        await AppHarness.dispose(tester);
      },
    );

    testWidgets('M27 shows the version, the last update and the licences', (
      tester,
    ) async {
      await openMore(tester);
      await tester.tap(find.byKey(const Key('more.about')));
      await tester.pumpAndSettle();

      expect(currentRoute(), '/about');
      expect(find.text('1.0.0 (1)'), findsOneWidget);
      expect(find.byKey(const Key('about.sync')), findsOneWidget);
      expect(find.text('لسا'), findsNothing, reason: 'home has loaded once');

      await tester.tap(find.byKey(const Key('about.licences')));
      await tester.pumpAndSettle();
      expect(find.byType(LicensePage), findsOneWidget);

      await AppHarness.dispose(tester);
    });
  });
}
