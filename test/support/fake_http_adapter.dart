import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

typedef AdapterHandler = FutureOr<ResponseBody> Function(
  RequestOptions options,
  int index,
);

/// Answers requests from a script and records them. No socket is opened, so no test can reach a real API.
class FakeHttpAdapter implements HttpClientAdapter {
  FakeHttpAdapter(this.handler);

  final AdapterHandler handler;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return handler(options, requests.length - 1);
  }

  /// The requests made to paths ending with [suffix].
  List<RequestOptions> requestsTo(String suffix) =>
      requests.where((r) => r.path.endsWith(suffix)).toList();

  @override
  void close({bool force = false}) {}
}

/// A JSON response with [status] and an optional [body].
ResponseBody jsonResponse(int status, [Object? body]) {
  return ResponseBody.fromString(
    body == null ? '' : jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}
