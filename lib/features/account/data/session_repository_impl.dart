import '../../../core/errors/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/interceptors/auth_interceptor.dart';
import '../../../core/network/json_reader.dart';
import '../domain/sessions.dart';

/// Rows: `{sessionId, userId, firstName, lastName, email, phone, userType, companyId, current, connected, startedAt,
/// lastActivityAt (nanoseconds), expiresAt, device}` in a `content` page (web `docs/API_STATUS.md`, verified for a super admin).
class SessionRepositoryImpl implements SessionRepository {
  SessionRepositoryImpl({required this.api});

  final ApiClient api;

  static const pageSize = 100;
  static const maxPages = 50;

  @override
  Future<List<AccountSession>> ownSessions(String userId) async {
    final own = <AccountSession>[];
    for (var page = 0; page < maxPages; page++) {
      final result = JsonReader.page(
        await api.get(
          ApiEndpoints.sessions,
          query: {'page': page, 'size': pageSize},
        ),
        _sessionOf,
        context: 'sessions',
      );
      own.addAll(result.items.where((s) => s.userId == userId));
      if (!result.hasNext) {
        break;
      }
    }
    own.sort((a, b) {
      if (a.current != b.current) {
        return a.current ? -1 : 1;
      }
      final at = a.lastActivityAt ?? a.startedAt ?? DateTime(0);
      final bt = b.lastActivityAt ?? b.startedAt ?? DateTime(0);
      return bt.compareTo(at);
    });
    return own;
  }

  @override
  Future<void> endSession({
    required String userId,
    required String sessionId,
  }) async {
    try {
      await api.delete(
        ApiEndpoints.session(userId, sessionId),
        extra: const {AuthInterceptor.noAutoRetryKey: true},
      );
    } on AppFailure catch (error) {
      // 404 `SESSION_NOT_FOUND`: it ended already (it expired, or another device signed in).
      if (error.kind != FailureKind.notFound) {
        rethrow;
      }
    }
  }

  static AccountSession _sessionOf(JsonMap json) {
    final id = JsonReader.string(json, 'sessionId');
    final user = JsonReader.string(json, 'userId');
    if (id == null || user == null) {
      throw AppFailure.malformed('sessions');
    }
    return AccountSession(
      sessionId: id,
      userId: user,
      current: JsonReader.boolean(json, 'current') ?? false,
      connected: JsonReader.boolean(json, 'connected') ?? false,
      startedAt: _instant(JsonReader.string(json, 'startedAt')),
      lastActivityAt: _instant(JsonReader.string(json, 'lastActivityAt')),
      expiresAt: _instant(JsonReader.string(json, 'expiresAt')),
      device: _deviceOf(JsonReader.optionalObject(json, 'device')),
    );
  }

  /// `device: null`, or every field null, is no device.
  static SessionDevice? _deviceOf(JsonMap? json) {
    if (json == null) {
      return null;
    }
    String? text(String key) => JsonReader.string(json, key)?.trim();
    final device = SessionDevice(
      platform: text('platform')?.toUpperCase(),
      manufacturer: text('manufacturer'),
      model: text('model'),
      osName: text('osName'),
      osVersion: text('osVersion'),
      browser: text('browser'),
      browserVersion: text('browserVersion'),
      appVersion: text('appVersion'),
    );
    return device.name == null &&
            device.system == null &&
            device.appVersion == null
        ? null
        : device;
  }

  /// The gateway sends nanoseconds; Dart keeps microseconds, so the extra digits are dropped first.
  static DateTime? _instant(String? raw) {
    if (raw == null) {
      return null;
    }
    final trimmed = raw.replaceFirstMapped(
      RegExp(r'(\.\d{6})\d+'),
      (m) => m[1]!,
    );
    return DateTime.tryParse(trimmed)?.toUtc();
  }
}
