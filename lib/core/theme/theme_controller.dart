import 'dart:async';
import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../storage/app_preferences.dart';
import 'app_tokens.dart';

/// The appearance the user chose (M24): light, dark, or the phone's own setting.
enum AppThemeMode {
  light,
  dark,
  system;

  static AppThemeMode fromName(String? name) =>
      values.where((m) => m.name == name).firstOrNull ?? system;
}

/// Light or dark, applied at once and kept on the device (the backend has no field for it, docs/QUESTIONS.md Q36).
///
/// The screens read [AppColors] while they build, so a switch sets the palette and then rebuilds every widget
/// (`Get.forceAppUpdate`), not only those that depend on the theme. «System» follows the phone, also while the app
/// is open.
class ThemeController extends GetxController with WidgetsBindingObserver {
  ThemeController({
    required AppPreferences preferences,
    Brightness Function()? platformBrightness,
  }) : _preferences = preferences,
       _platformBrightness =
           platformBrightness ??
           (() => PlatformDispatcher.instance.platformBrightness),
       mode = AppThemeMode.fromName(preferences.themeMode).obs;

  final AppPreferences _preferences;
  final Brightness Function() _platformBrightness;

  final Rx<AppThemeMode> mode;

  /// The palette in use; the app widget rebuilds its theme on it.
  final isDark = false.obs;

  @override
  void onInit() {
    super.onInit();
    _apply(rebuild: false);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangePlatformBrightness() {
    if (mode.value == AppThemeMode.system) {
      _apply();
    }
  }

  Future<void> setMode(AppThemeMode next) async {
    mode.value = next;
    _apply();
    await _preferences.setThemeMode(next.name);
  }

  void _apply({bool rebuild = true}) {
    final dark = switch (mode.value) {
      AppThemeMode.light => false,
      AppThemeMode.dark => true,
      AppThemeMode.system => _platformBrightness() == Brightness.dark,
    };
    final changed = dark != AppColors.dark;
    AppColors.dark = dark;
    isDark.value = dark;
    if (rebuild && changed) {
      _rebuildAll();
    }
  }

  /// Marks every widget of the tree for a new build, so those that read [AppColors] take the new palette. (The hot
  /// reload path, `performReassemble`, also schedules a warm-up frame, which a running app does not need.)
  static void _rebuildAll() {
    void visit(Element element) {
      element.markNeedsBuild();
      element.visitChildren(visit);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(visit);
  }
}
