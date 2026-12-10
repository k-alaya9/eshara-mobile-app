import 'package:fleet_platform_mobile/core/storage/app_preferences.dart';
import 'package:fleet_platform_mobile/core/theme/app_tokens.dart';
import 'package:fleet_platform_mobile/core/theme/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../../support/app_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AppColors.dark = false);

  group('ThemeController', () {
    test('«system» follows the phone; a choice is applied and kept', () async {
      var phone = Brightness.dark;
      final preferences = MemoryAppPreferences();
      final controller = ThemeController(
        preferences: preferences,
        platformBrightness: () => phone,
      )..onInit();
      addTearDown(controller.onClose);

      expect(controller.mode.value, AppThemeMode.system);
      expect(AppColors.dark, isTrue);
      expect(AppColors.surface, const Color(0xFF151B21));

      phone = Brightness.light;
      controller.didChangePlatformBrightness();
      expect(AppColors.dark, isFalse);
      expect(AppColors.surface, const Color(0xFFFFFFFF));

      await controller.setMode(AppThemeMode.dark);
      expect(AppColors.dark, isTrue);
      expect(preferences.themeMode, 'dark');

      phone = Brightness.light;
      controller.didChangePlatformBrightness();
      expect(AppColors.dark, isTrue, reason: 'an explicit choice wins');
    });

    test(
      'status colours keep their hue and get a dark tint and a light ink',
      () {
        AppColors.dark = false;
        final lightTint = FeedbackColors.danger.tint;
        AppColors.dark = true;
        final darkTint = FeedbackColors.danger.tint;
        final darkInk = FeedbackColors.danger.ink;
        expect(darkTint, isNot(lightTint));
        expect(darkTint.computeLuminance(), lessThan(.1));
        expect(darkInk.computeLuminance(), greaterThan(.2));
      },
    );
  });

  testWidgets('M24 switches to dark at once, then back to light', (
    tester,
  ) async {
    final harness = AppHarness()..home = FakeHomeRepository(designSnapshot);
    harness.register();
    harness.signIn(managerSession());
    AppHarness.phoneScreen(tester);
    await tester.pumpWidget(harness.app(route: routes.home));
    await tester.pumpAndSettle();
    Get.toNamed<void>('/settings');
    await tester.pumpAndSettle();

    expect(AppColors.dark, isFalse);
    await tester.tap(find.byKey(const Key('settings.theme.dark')));
    await tester.pumpAndSettle();
    expect(AppColors.dark, isTrue);
    expect(harness.preferences.themeMode, 'dark');
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).last);
    expect(
      Theme.of(tester.element(find.byWidget(scaffold))).brightness,
      Brightness.dark,
    );

    await tester.tap(find.byKey(const Key('settings.theme.light')));
    await tester.pumpAndSettle();
    expect(AppColors.dark, isFalse);
    expect(harness.preferences.themeMode, 'light');

    await AppHarness.dispose(tester);
  });
}
