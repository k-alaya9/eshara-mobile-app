import 'dart:async';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// What the phone tells the server about itself on every sign-in call (`device` of `POST /auth/login`, session device
/// guide 2026-11-19). The server keeps it with the session and shows it in `GET /authentication/api/v1/sessions`.
///
/// Every field is optional: an unknown one is left out, never sent as "unknown". The values are for display only.
abstract interface class SessionDeviceSource {
  /// The `device` object, possibly empty. Never throws.
  Future<Map<String, String>> read();
}

/// Cleans the fields as the server would: trimmed, empty ones left out, at most 64 characters.
Map<String, String> sessionDeviceFields(Map<String, String?> raw) {
  return {
    for (final entry in raw.entries)
      if (entry.value?.trim() case final value? when value.isNotEmpty)
        entry.key: value.length > 64 ? value.substring(0, 64) : value,
  };
}

/// Reads the device once with `device_info_plus` and `package_info_plus`, then keeps it for the app's life.
class PlatformSessionDevice implements SessionDeviceSource {
  PlatformSessionDevice({DeviceInfoPlugin? info})
    : _info = info ?? DeviceInfoPlugin();

  final DeviceInfoPlugin _info;
  Future<Map<String, String>>? _cached;

  /// A sign-in never waits long for this.
  static const _timeout = Duration(seconds: 2);

  @override
  Future<Map<String, String>> read() {
    return _cached ??= _read().timeout(
      _timeout,
      onTimeout: () {
        _cached = null;
        return const {};
      },
    );
  }

  Future<Map<String, String>> _read() async {
    try {
      final appVersion = await _appVersion();
      if (Platform.isAndroid) {
        final a = await _info.androidInfo;
        return sessionDeviceFields({
          'platform': 'ANDROID',
          'manufacturer': _capitalised(a.manufacturer),
          'model': a.model,
          'osName': 'Android',
          'osVersion': a.version.release,
          'appVersion': appVersion,
        });
      }
      if (Platform.isIOS) {
        final i = await _info.iosInfo;
        return sessionDeviceFields({
          'platform': 'IOS',
          'manufacturer': 'Apple',
          // The identifier (`iPhone15,2`), not the marketing name; the screens may translate it.
          'model': i.utsname.machine,
          'osName': i.systemName,
          'osVersion': i.systemVersion,
          'appVersion': appVersion,
        });
      }
      // Desktop and test hosts: only what is certain.
      return sessionDeviceFields({'appVersion': appVersion});
    } on Object {
      // The sign-in must not fail or wait because of the device details.
      _cached = null;
      return const {};
    }
  }

  static Future<String?> _appVersion() async {
    try {
      final pkg = await PackageInfo.fromPlatform();
      if (pkg.version.isEmpty) {
        return null;
      }
      return pkg.buildNumber.isEmpty
          ? pkg.version
          : '${pkg.version}+${pkg.buildNumber}';
    } on Object {
      return null;
    }
  }

  /// Some makers report themselves in lower case (`samsung`).
  static String _capitalised(String value) {
    final text = value.trim();
    if (text.isEmpty || text != text.toLowerCase()) {
      return text;
    }
    return text[0].toUpperCase() + text.substring(1);
  }
}
