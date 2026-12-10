import 'package:hive_ce/hive.dart';

/// Small, non-sensitive app settings that survive restarts: the chosen language, whether the welcome slides were
/// seen, and which cached home belongs to the last signed-in user. Never tokens or personal data.
abstract interface class AppPreferences {
  String? get languageCode;
  Future<void> setLanguageCode(String code);

  bool get welcomeSeen;
  Future<void> setWelcomeSeen();

  /// The cache key of the last signed-in user's home (see `HomeCacheKey`), so a cold start without network can open
  /// their saved data. Cleared on sign-out.
  String? get lastHomeKey;
  Future<void> setLastHomeKey(String? key);

  /// `light`, `dark` or `system` (M24); null until the user chooses.
  String? get themeMode;
  Future<void> setThemeMode(String mode);
}

/// [AppPreferences] in a plain Hive box.
class HiveAppPreferences implements AppPreferences {
  HiveAppPreferences(this._box);

  static const boxName = 'prefs';

  static Future<HiveAppPreferences> open() async =>
      HiveAppPreferences(await Hive.openBox<String>(boxName));

  final Box<String> _box;

  @override
  String? get languageCode => _box.get('language');

  @override
  Future<void> setLanguageCode(String code) => _box.put('language', code);

  @override
  bool get welcomeSeen => _box.get('welcomeSeen') == 'true';

  @override
  Future<void> setWelcomeSeen() => _box.put('welcomeSeen', 'true');

  @override
  String? get lastHomeKey => _box.get('lastHomeKey');

  @override
  Future<void> setLastHomeKey(String? key) =>
      key == null ? _box.delete('lastHomeKey') : _box.put('lastHomeKey', key);

  @override
  String? get themeMode => _box.get('themeMode');

  @override
  Future<void> setThemeMode(String mode) => _box.put('themeMode', mode);
}

/// [AppPreferences] in memory, for tests.
class MemoryAppPreferences implements AppPreferences {
  MemoryAppPreferences({
    this.languageCode,
    this.welcomeSeen = false,
    this.lastHomeKey,
    this.themeMode,
  });

  @override
  String? languageCode;

  @override
  bool welcomeSeen;

  @override
  String? lastHomeKey;

  @override
  Future<void> setLanguageCode(String code) async => languageCode = code;

  @override
  Future<void> setWelcomeSeen() async => welcomeSeen = true;

  @override
  Future<void> setLastHomeKey(String? key) async => lastHomeKey = key;

  @override
  String? themeMode;

  @override
  Future<void> setThemeMode(String mode) async => themeMode = mode;
}
