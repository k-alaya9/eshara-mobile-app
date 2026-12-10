import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../storage/app_preferences.dart';

/// The app's language. Arabic (right to left) is the default; the choice is kept across restarts, and switching
/// flips the direction at once (M02, M03).
class LocaleController extends GetxController {
  LocaleController({required AppPreferences preferences})
    : _preferences = preferences,
      locale = Locale(_supportedOrDefault(preferences.languageCode)).obs;

  static const supported = [Locale('ar'), Locale('en')];

  final AppPreferences _preferences;
  final Rx<Locale> locale;

  bool get isArabic => locale.value.languageCode == 'ar';

  @override
  void onInit() {
    super.onInit();
    // The saved language also drives `Accept-Language` from the first request on.
    Get.locale = locale.value;
  }

  Future<void> setLanguage(String code) async {
    final next = Locale(_supportedOrDefault(code));
    // GetMaterialApp prefers `Get.locale` over its own parameter; the app widget rebuilds on [locale].
    Get.locale = next;
    locale.value = next;
    await _preferences.setLanguageCode(next.languageCode);
  }

  Future<void> toggle() => setLanguage(isArabic ? 'en' : 'ar');

  static String _supportedOrDefault(String? code) => code == 'en' ? 'en' : 'ar';
}
