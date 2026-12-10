import 'package:dio/dio.dart';

import '../../errors/failure_mapper.dart';
import '../../session/session_events.dart';
import '../../storage/token_storage.dart';
import '../token_refresher.dart';

/// Attaches the access token and recovers from expired tokens, following INTEGRATION_CONTRACT §3.5:
///
/// - Before a request, a token past its renewal time (80 % of `expiresIn`) is refreshed first.
/// - 401 `GATEWAY-002` (expired), `UA000` (session not accepted) or any other 401 to a signed request: refresh once
///   and retry the request once. A refused refresh (`AUTH-003`) ends the session.
/// - 401 `GATEWAY-001` (invalid token): the session ends at once; a refresh cannot fix a token the Gateway refuses.
///
/// Requests flagged [noAutoRetryKey] are never replayed: they refresh the token for later calls but return the 401 to
/// the caller. Concurrent 401s share one refresh through [TokenRefresher]; a request that failed with an old token
/// (because another request has just refreshed) is retried with the new token without a second refresh.
///
/// This is a plain [Interceptor]: a retry awaited inside a queued handler would wait for its own error handling and
/// deadlock when the retry fails too.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this.dio,
    required this.tokens,
    required this.refresher,
    required this.sessionEvents,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// Set on requests that must go out without a token (login, refresh, password reset).
  static const skipAuthKey = 'skipAuth';

  /// Set on non-idempotent, sensitive requests (commands, incident actions, approvals). Never replayed after a 401.
  static const noAutoRetryKey = 'noAutoRetry';

  /// Server-independent code for a 401 that is returned after a successful renewal (see [_renewedNotReplayed]).
  static const renewedNotReplayedCode = 'TOKEN_RENEWED';

  static const _retriedKey = 'authRetried';
  static const _invalidTokenCode = 'GATEWAY-001';

  final Dio dio;
  final TokenStorage tokens;
  final TokenRefresher refresher;
  final SessionEvents sessionEvents;
  final DateTime Function() _clock;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra[skipAuthKey] == true) {
      return handler.next(options);
    }
    var stored = await tokens.read();
    if (stored != null && stored.shouldRenew(_clock())) {
      switch (await refresher.refresh()) {
        case RefreshOutcome.refreshed:
          stored = await tokens.read();
        case RefreshOutcome.denied:
          await _endSession(SessionEndReason.session);
          stored = null;
        case RefreshOutcome.unavailable:
          // Keep the current token: it may still be valid, and a 401 will try again.
          break;
      }
    }
    if (stored != null) {
      options.headers['Authorization'] = 'Bearer ${stored.accessToken}';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final sentWith = options.headers['Authorization'];
    if (err.response?.statusCode != 401 ||
        options.extra[skipAuthKey] == true ||
        options.extra[_retriedKey] == true ||
        sentWith == null) {
      // A request sent without a token has nothing to renew.
      return handler.next(err);
    }

    final code = FailureMapper.errorCodeOf(err.response?.data);
    // The gateway asks for a fresh sign-in before a sensitive action. Refreshing will not satisfy that.
    if (code == 'REAUTHENTICATION_REQUIRED') {
      return handler.next(err);
    }

    final current = await tokens.read();
    if (current != null && sentWith != 'Bearer ${current.accessToken}') {
      // Another request refreshed the token while this one was in flight.
      return _retry(options, current.accessToken, handler, err);
    }

    if (code == _invalidTokenCode) {
      await _endSession(SessionEndReason.session);
      return handler.next(err);
    }

    final outcome = await refresher.refresh();
    switch (outcome) {
      case RefreshOutcome.refreshed:
        if (options.extra[noAutoRetryKey] == true) {
          // The token was renewed, but the server did not run this request (a 401 means it was refused), so the
          // caller decides whether to send it again. Reported as a 401 with its own code, not as a session end.
          return handler.next(_renewedNotReplayed(err));
        }
        final fresh = await tokens.read();
        if (fresh == null) {
          return handler.next(err);
        }
        return _retry(options, fresh.accessToken, handler, err);
      case RefreshOutcome.denied:
        await _endSession(
          sessionEndReasonFor(code) ?? SessionEndReason.session,
        );
        return handler.next(err);
      case RefreshOutcome.unavailable:
        return handler.next(err);
    }
  }

  Future<void> _endSession(SessionEndReason reason) async {
    if (await tokens.read() == null) {
      // Already ended by a concurrent request: report it once.
      return;
    }
    await tokens.clear();
    sessionEvents.notifyEnded(reason);
  }

  /// The 401 the caller receives when a renewed token was not replayed. Its code is not a session code, so it maps to
  /// an ordinary, retryable unauthorized failure.
  static DioException _renewedNotReplayed(DioException err) {
    final options = err.requestOptions;
    return DioException.badResponse(
      statusCode: 401,
      requestOptions: options,
      response: Response<Object?>(
        requestOptions: options,
        statusCode: 401,
        data: {
          'code': renewedNotReplayedCode,
          'message': 'Your session was renewed. Send the action again if you still want it.',
        },
      ),
    );
  }

  Future<void> _retry(
    RequestOptions options,
    String accessToken,
    ErrorInterceptorHandler handler,
    DioException original,
  ) async {
    options.headers['Authorization'] = 'Bearer $accessToken';
    options.extra[_retriedKey] = true;
    try {
      final response = await dio.fetch<Object?>(options);
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }
}
