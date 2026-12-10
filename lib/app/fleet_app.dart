import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../core/di/app_binding.dart';
import '../core/localization/locale_controller.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/app_tokens.dart';
import '../core/theme/theme_controller.dart';
import '../l10n/generated/app_localizations.dart';
import 'app_routes.dart';

/// The application widget. Arabic (RTL) by default; it rebuilds with the new locale when the language changes, and
/// with the new theme when the appearance changes (the navigator keeps its pages in both cases).
class FleetApp extends StatelessWidget {
  const FleetApp({super.key, this.initialRoute = AppRoutes.splash});

  final String initialRoute;

  @override
  Widget build(BuildContext context) {
    final language = Get.find<LocaleController>();
    final appearance = Get.isRegistered<ThemeController>()
        ? Get.find<ThemeController>()
        : null;
    return Obx(() {
      // Read so the app widget rebuilds its theme when the palette changes.
      final dark = appearance?.isDark.value ?? AppColors.dark;
      return GetMaterialApp(
        onGenerateTitle: (context) => AppLocalizations.of(context).appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.current(),
        locale: language.locale.value,
        fallbackLocale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        initialBinding: AppBinding(),
        initialRoute: initialRoute,
        getPages: appPages,
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
          child: child ?? const SizedBox.shrink(),
        ),
      );
    });
  }
}
