import 'package:flutter/foundation.dart';

import '../errors/app_failure.dart';

/// Build-time configuration. Values come from `--dart-define` or `--dart-define-from-file`; no secret is compiled in.
///
/// The development values live in `env/dev.json`:
/// `flutter run -d emulator-5554 --dart-define-from-file=env/dev.json`
///
/// Moving to HTTPS later is a change of `API_BASE_URL` in that file, plus removing the host from
/// `API_CLEARTEXT_HOSTS`. No source code changes.
abstract final class AppConfig {
  /// Gateway base URL (for example `http://host:8080`). The backend contract names the Gateway as the only entry
  /// point for Flutter; the web's `/gw` proxy is for browsers. A trailing slash is accepted.
  static const String apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Optional realtime URL. When empty it is derived from [apiBaseUrl] as `<base>/ws/realtime`.
  static const String realtimeUrl = String.fromEnvironment('REALTIME_URL');

  /// The monitoring centre's phone number, shown on the sign-in and home screens. The backend has no endpoint for it
  /// (it comes from the product's general settings), so it is a build value. Empty hides the number.
  static const String monitoringPhone = String.fromEnvironment(
    'MONITORING_PHONE',
  );

  /// The support e-mail (M27). No endpoint has it either; empty hides the row.
  static const String supportEmail = String.fromEnvironment('SUPPORT_EMAIL');

  /// «1.0.0 (1)» on M27. Release builds pass the pubspec version with `--dart-define=APP_VERSION=…`.
  static const String appVersion = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '1.0.0 (1)',
  );

  /// Where the map opens when no vehicle has a position (Damascus).
  static const double mapDefaultLatitude = 33.5138;
  static const double mapDefaultLongitude = 36.2765;

  /// Comma-separated hosts that may use plain HTTP and WS. Loopback hosts are always allowed in debug and profile
  /// builds. Release builds never allow plain HTTP, whatever this says.
  static const String cleartextHosts = String.fromEnvironment(
    'API_CLEARTEXT_HOSTS',
  );

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration sendTimeout = Duration(seconds: 20);
  static const Duration receiveTimeout = Duration(seconds: 30);

  /// A position older than this is presented as last known, never as live. This is an app presentation rule,
  /// not a value returned by the backend.
  static const Duration liveWindow = Duration(minutes: 5);

  /// Realtime heartbeat: a `ping` is sent this often, and the link is treated as dead after [realtimeSilenceLimit]
  /// without any inbound frame (the web client uses the same 25 s keep-alive).
  static const Duration realtimeHeartbeat = Duration(seconds: 25);
  static const Duration realtimeSilenceLimit = Duration(seconds: 60);

  /// Consecutive failed connection attempts before the realtime client stops and reports itself offline.
  static const int realtimeMaxFailures = 5;

  /// A live position older than this is greyed out (REALTIME_CONTRACT §5; the web uses the same 10 minutes).
  static const Duration realtimeStaleAfter = Duration(minutes: 10);

  /// The home screen refreshes its counters, banner and alerts this often while it is open (M07: ≤ 10 s).
  static const Duration homePollInterval = Duration(seconds: 10);

  /// Cached home data older than this is shown with a "data is old" warning (M07 rule 3).
  static const Duration cacheStaleAfter = Duration(hours: 24);

  /// The access token is renewed once this share of its lifetime (`expiresIn`) has passed (INTEGRATION_CONTRACT §3.2).
  static const double tokenRenewShare = 0.8;

  static const Set<String> _loopbackHosts = {
    'localhost',
    '127.0.0.1',
    '10.0.2.2',
    '::1',
  };

  /// The validated gateway base URL, without a trailing slash. Request paths start with `/`, so
  /// `base + path` gives exactly one `/gw` segment. Throws [AppFailure] (kind `configuration`) when the value is
  /// missing, unsafe, or not allowed in this build.
  static Uri apiBaseUri() {
    return resolveServiceUri(
      apiBaseUrl,
      name: 'API_BASE_URL',
      cleartextHosts: parseHostList(cleartextHosts),
      releaseMode: kReleaseMode,
    );
  }

  /// The realtime WebSocket: `REALTIME_URL` when set, else `<apiBase>/ws/realtime` with `wss` for HTTPS and `ws` for
  /// HTTP. The access token goes in the handshake's `Authorization` header, never in this URL.
  static Uri realtimeUri() {
    final custom = realtimeUrl.trim();
    if (custom.isEmpty) return realtimeUriFor(apiBaseUri());
    final parsed = resolveServiceUri(
      custom,
      name: 'REALTIME_URL',
      cleartextHosts: parseHostList(cleartextHosts),
      releaseMode: kReleaseMode,
    );
    return parsed.replace(scheme: _websocketScheme(parsed.scheme));
  }

  /// The realtime URL for a gateway base. Pure, so the derivation can be tested without a build flag.
  static Uri realtimeUriFor(Uri apiBase) {
    return apiBase.replace(
      scheme: _websocketScheme(apiBase.scheme),
      path: '${apiBase.path}/ws/realtime',
    );
  }

  /// Splits a comma-separated host list, trimming blanks and lower-casing the names.
  static Set<String> parseHostList(String raw) {
    return {
      for (final part in raw.split(','))
        if (part.trim().isNotEmpty) part.trim().toLowerCase(),
    };
  }

  /// Validates a service URL and returns it with its path normalised (no trailing slash).
  ///
  /// - HTTPS and WSS are always accepted.
  /// - HTTP and WS are accepted only for loopback hosts, or hosts in [cleartextHosts], and only when [releaseMode]
  ///   is false.
  /// - A query string or fragment is refused. Credentials belong in headers, not in the base URL.
  static Uri resolveServiceUri(
    String raw, {
    required String name,
    Set<String> cleartextHosts = const {},
    bool releaseMode = false,
  }) {
    final value = raw.trim();
    final uri = Uri.tryParse(value);
    if (value.isEmpty || uri == null || !uri.hasAuthority || uri.host.isEmpty) {
      throw AppFailure(
        kind: FailureKind.configuration,
        message:
            '$name is missing or invalid. Start the app with --dart-define-from-file=env/dev.json.',
      );
    }
    if (uri.hasQuery || uri.hasFragment) {
      throw AppFailure(
        kind: FailureKind.configuration,
        message: '$name must not contain a query string or fragment.',
      );
    }
    final secure = uri.scheme == 'https' || uri.scheme == 'wss';
    if (!secure) {
      final host = uri.host.toLowerCase();
      final allowed =
          !releaseMode &&
          (_loopbackHosts.contains(host) || cleartextHosts.contains(host));
      if (!allowed) {
        throw AppFailure(
          kind: FailureKind.configuration,
          message: releaseMode
              ? '$name must use HTTPS in release builds.'
              : '$name must use HTTPS. Plain HTTP is allowed only for hosts listed in API_CLEARTEXT_HOSTS.',
        );
      }
    }
    final path = uri.path.replaceAll(RegExp(r'/+$'), '');
    return uri.replace(path: path);
  }

  static String _websocketScheme(String httpScheme) {
    return switch (httpScheme) {
      'https' || 'wss' => 'wss',
      _ => 'ws',
    };
  }
}
