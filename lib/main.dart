import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import 'app/fleet_app.dart';
import 'core/cache/cache_store.dart';
import 'core/connectivity/connectivity_service.dart';
import 'core/localization/locale_controller.dart';
import 'core/storage/app_preferences.dart';
import 'core/theme/theme_controller.dart';
import 'features/notifications/data/push/push_messaging.dart';
import 'firebase_options.dart';

/// Start: open local storage, register the app-wide services, then show the splash, which restores the session.
///
/// Run with the server settings: `flutter run --dart-define-from-file=env/dev.json`.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (await _startFirebase() && FirebasePushMessaging.isSupported) {
    Get.put<PushMessaging>(FirebasePushMessaging(), permanent: true);
  }
  await Hive.initFlutter();

  final AppPreferences preferences;
  try {
    preferences = await HiveAppPreferences.open();
  } on Object {
    // Storage unavailable: the app still runs, it just forgets the language and the welcome slides.
    return _run(MemoryAppPreferences(), MemoryCacheStore());
  }
  CacheStore cache;
  try {
    cache = await HiveCacheStore.open();
  } on Object {
    // No keystore or a damaged box: work without an offline cache rather than not at all.
    cache = MemoryCacheStore();
  }
  _run(preferences, cache);
}

/// Firebase is configured for Android and iOS only. Without it the app still runs.
Future<bool> _startFirebase() async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    return true;
  } on Object catch (error) {
    debugPrint('Firebase did not start: $error');
    return false;
  }
}

void _run(AppPreferences preferences, CacheStore cache) {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'IBM Plex Sans Arabic',
      'IBM Plex Mono',
    ], await rootBundle.loadString('assets/fonts/OFL-IBMPlex.txt'));
  });
  Get.put<AppPreferences>(preferences, permanent: true);
  Get.put<CacheStore>(cache, permanent: true);
  Get.put<ConnectivityService>(ConnectivityService(), permanent: true);
  Get.put<LocaleController>(
    LocaleController(preferences: preferences),
    permanent: true,
  );
  Get.put<ThemeController>(
    ThemeController(preferences: preferences),
    permanent: true,
  );
  runApp(const FleetApp());
}
