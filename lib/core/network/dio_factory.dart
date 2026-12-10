import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../session/session_events.dart';
import '../storage/token_storage.dart';
import 'interceptors/auth_interceptor.dart';
import 'interceptors/safe_log_interceptor.dart';
import 'token_refresher.dart';

/// The app's HTTP stack: one [Dio] and one [TokenRefresher]. The refresher is shared with the realtime link, so every
/// refresh goes through the same single-flight attempt.
class ApiNetwork {
  const ApiNetwork._(this.dio, this.refresher);

  /// [adapter] is for tests: a fake adapter means no request leaves the process. Certificate validation is never
  /// relaxed here. [language] gives the `Accept-Language` of each request (`ar` or `en`), which selects the language
  /// of the server's error messages.
  factory ApiNetwork({
    required Uri baseUri,
    required TokenStorage tokens,
    required SessionEvents sessionEvents,
    String Function()? language,
    HttpClientAdapter? adapter,
    DateTime Function()? clock,
  }) {
    final refresher = TokenRefresher(
      tokens: tokens,
      dio: _plainDio(baseUri, adapter, language),
      clock: clock,
    );
    final dio = _plainDio(baseUri, adapter, language);
    dio.interceptors.add(
      AuthInterceptor(
        dio: dio,
        tokens: tokens,
        refresher: refresher,
        sessionEvents: sessionEvents,
        clock: clock,
      ),
    );
    if (kDebugMode) {
      dio.interceptors.add(SafeLogInterceptor());
    }
    return ApiNetwork._(dio, refresher);
  }

  final Dio dio;
  final TokenRefresher refresher;

  static Dio _plainDio(
    Uri baseUri,
    HttpClientAdapter? adapter,
    String Function()? language,
  ) {
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUri.toString(),
        connectTimeout: AppConfig.connectTimeout,
        sendTimeout: AppConfig.sendTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        responseType: ResponseType.json,
        contentType: Headers.jsonContentType,
        // `Source: API` on every request: the team's choice (2026-11-12), so the server can tell the app from the web.
        // The Gateway adds `Source: WEB` only when the header is missing (contract §2). On 2026-11-11 a 401 on
        // `GET /authentication/profiles` right after the e-mailed code went away without this header: if it comes
        // back, check this value first (docs/API_INTEGRATION.md, open point 11).
        headers: const {'Accept': 'application/json', 'Source': 'API'},
      ),
    );
    if (language != null) {
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            options.headers['Accept-Language'] = language();
            handler.next(options);
          },
        ),
      );
    }
    if (adapter != null) {
      dio.httpClientAdapter = adapter;
    }
    return dio;
  }
}
