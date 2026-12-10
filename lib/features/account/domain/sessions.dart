/// The device a session was opened from, as its app sent it at sign-in (session device guide 2026-11-19). Every
/// field may be null. Display only: any client can write anything here.
class SessionDevice {
  const SessionDevice({
    this.platform,
    this.manufacturer,
    this.model,
    this.osName,
    this.osVersion,
    this.browser,
    this.browserVersion,
    this.appVersion,
  });

  /// `ANDROID`, `IOS` or `WEB`.
  final String? platform;
  final String? manufacturer;
  final String? model;
  final String? osName;
  final String? osVersion;
  final String? browser;
  final String? browserVersion;
  final String? appVersion;

  bool get isWeb => platform == 'WEB' || (browser != null && model == null);

  /// «Samsung SM-S918B» on a phone, «Google Chrome 131» in a browser. Null when neither is known.
  String? get name {
    final major = browserVersion?.split('.').first;
    final parts = isWeb
        ? [browser, if (browser != null) major]
        : [
            // «Apple iPhone15,2» reads better as «iPhone15,2».
            if (manufacturer != null &&
                !(model?.toLowerCase().startsWith(
                      manufacturer!.toLowerCase(),
                    ) ??
                    false) &&
                !(manufacturer == 'Apple' && model != null))
              manufacturer,
            model,
          ];
    final text = parts.whereType<String>().join(' ').trim();
    return text.isEmpty ? null : text;
  }

  /// «Android 14», «Windows 11».
  String? get system {
    final text = [osName, osVersion].whereType<String>().join(' ').trim();
    return text.isEmpty ? null : text;
  }
}

/// One open session of the signed-in account: its times, whether it is this one and connected now, and the device
/// it was opened from when that device said.
class AccountSession {
  const AccountSession({
    required this.sessionId,
    required this.userId,
    this.current = false,
    this.connected = false,
    this.startedAt,
    this.lastActivityAt,
    this.expiresAt,
    this.device,
  });

  final String sessionId;
  final String userId;

  /// The session of this device: it is ended by signing out, not from the list.
  final bool current;
  final bool connected;
  final DateTime? startedAt;
  final DateTime? lastActivityAt;
  final DateTime? expiresAt;

  /// Null for a session opened without device details (or before the server kept them).
  final SessionDevice? device;
}

/// The account's own sessions (M26).
///
/// `GET /authentication/api/v1/sessions` lists every open session and is the super admin's (`SESSION_READ`); other
/// accounts are expected to get 403, which callers show as «not available». Ending one session is
/// `DELETE …/sessions/{userId}/{sessionId}` (`SESSION_TERMINATE`).
abstract interface class SessionRepository {
  /// The open sessions of [userId], this device's first.
  Future<List<AccountSession>> ownSessions(String userId);

  /// Ends one session of [userId]. A session that is already gone counts as ended.
  Future<void> endSession({required String userId, required String sessionId});
}
