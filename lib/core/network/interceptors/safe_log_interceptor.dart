import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Development-only traffic log: method, path, status and duration.
///
/// It never prints headers, bodies or query strings: those carry tokens, phone numbers, e-mail addresses and
/// plates. It is only added in debug builds (see `createApiDio`).
class SafeLogInterceptor extends Interceptor {
  final Map<RequestOptions, Stopwatch> _timers = {};

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    _timers[options] = Stopwatch()..start();
    debugPrint('[api] -> ${options.method} ${options.uri.path}');
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    _log(response.requestOptions, '${response.statusCode}');
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final status = err.response?.statusCode;
    _log(err.requestOptions, status == null ? err.type.name : '$status');
    handler.next(err);
  }

  void _log(RequestOptions options, String status) {
    final elapsed = _timers.remove(options)?.elapsedMilliseconds;
    debugPrint(
      '[api] <- $status ${options.method} ${options.uri.path} (${elapsed ?? '?'} ms)',
    );
  }
}
