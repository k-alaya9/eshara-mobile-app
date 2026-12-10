import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../errors/failure_mapper.dart';
import 'json_reader.dart';

/// Thin wrapper over [Dio] used by every data source. Returns decoded JSON and converts every failure into an
/// `AppFailure`, so data sources never see a `DioException`.
class ApiClient {
  const ApiClient(this._dio);

  final Dio _dio;

  /// Sends one request. [extra] carries interceptor flags such as `AuthInterceptor.noAutoRetryKey`.
  Future<Object?> send(
    String method,
    String path, {
    Map<String, Object?>? query,
    Object? body,
    Map<String, String>? headers,
    Map<String, Object?> extra = const {},
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.request<Object?>(
        path,
        data: body,
        queryParameters: query == null ? null : JsonReader.cleanQuery(query),
        cancelToken: cancelToken,
        options: Options(method: method, headers: headers, extra: extra),
      );
      return response.data;
    } on DioException catch (error) {
      throw FailureMapper.fromDio(error);
    }
  }

  Future<Object?> get(
    String path, {
    Map<String, Object?>? query,
    CancelToken? cancelToken,
    Map<String, String>? headers,
  }) => send(
    'GET',
    path,
    query: query,
    cancelToken: cancelToken,
    headers: headers,
  );

  Future<Object?> post(
    String path, {
    Object? body,
    Map<String, String>? headers,
    Map<String, Object?> extra = const {},
    CancelToken? cancelToken,
  }) => send(
    'POST',
    path,
    body: body,
    headers: headers,
    extra: extra,
    cancelToken: cancelToken,
  );

  Future<Object?> put(
    String path, {
    Object? body,
    Map<String, Object?> extra = const {},
  }) => send('PUT', path, body: body, extra: extra);

  Future<Object?> patch(
    String path, {
    Object? body,
    Map<String, Object?> extra = const {},
  }) => send('PATCH', path, body: body, extra: extra);

  Future<Object?> delete(
    String path, {
    Map<String, Object?>? query,
    Map<String, Object?> extra = const {},
  }) => send('DELETE', path, query: query, extra: extra);

  /// Raw bytes of a file download (for example a document or an export).
  Future<Uint8List> getBytes(String path, {Map<String, Object?>? query}) async {
    try {
      final response = await _dio.request<List<int>>(
        path,
        queryParameters: query == null ? null : JsonReader.cleanQuery(query),
        options: Options(method: 'GET', responseType: ResponseType.bytes),
      );
      return Uint8List.fromList(response.data ?? const <int>[]);
    } on DioException catch (error) {
      throw FailureMapper.fromDio(error);
    }
  }
}
