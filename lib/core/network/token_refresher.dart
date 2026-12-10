import 'package:dio/dio.dart';

import '../errors/app_failure.dart';
import '../storage/token_storage.dart';
import 'api_endpoints.dart';
import 'interceptors/auth_interceptor.dart';
import 'json_reader.dart';

/// Result of one refresh attempt.
enum RefreshOutcome {
  /// New tokens were stored; the failed request may be retried.
  refreshed,

  /// The server rejected the refresh token (401 `AUTH-003`, or any other refusal). The session is over.
  denied,

  /// The server could not be reached or is busy. The session is kept and the next request tries again.
  unavailable,
}

/// Renews the access token with the refresh token. Concurrent callers share one in-flight attempt, so a burst of
/// 401 responses produces a single `/auth/refresh` call (INTEGRATION_CONTRACT §3.5: never refresh in a loop,
/// serialize concurrent refreshes).
///
/// The server answers `{accessToken, refreshToken, expiresIn}`. The refresh token is not rotated today, but a new
/// one is stored if the server ever sends one.
///
/// Uses its own [Dio] without the auth interceptor, so a 401 from the refresh endpoint cannot start another refresh.
class TokenRefresher {
  TokenRefresher({
    required this.tokens,
    required this.dio,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final TokenStorage tokens;
  final Dio dio;
  final DateTime Function() _clock;
  Future<RefreshOutcome>? _inFlight;

  Future<RefreshOutcome> refresh() {
    return _inFlight ??= _run().whenComplete(() => _inFlight = null);
  }

  Future<RefreshOutcome> _run() async {
    final current = await tokens.read();
    final refreshToken = current?.refreshToken;
    if (current == null || refreshToken == null) {
      return RefreshOutcome.denied;
    }
    try {
      final response = await dio.post<Object?>(
        ApiEndpoints.refresh,
        data: {'refreshToken': refreshToken},
        options: Options(extra: {AuthInterceptor.skipAuthKey: true}),
      );
      final body = JsonReader.asObject(response.data, context: 'token refresh');
      final access = JsonReader.string(body, 'accessToken');
      if (access == null) {
        return RefreshOutcome.denied;
      }
      await tokens.save(
        AuthTokens.issued(
          accessToken: access,
          refreshToken: JsonReader.string(body, 'refreshToken') ?? refreshToken,
          expiresIn: JsonReader.integer(body, 'expiresIn'),
          now: _clock(),
        ),
      );
      return RefreshOutcome.refreshed;
    } on AppFailure {
      return RefreshOutcome.denied;
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      final transient = status == null || status >= 500 || status == 429;
      return transient ? RefreshOutcome.unavailable : RefreshOutcome.denied;
    }
  }
}
