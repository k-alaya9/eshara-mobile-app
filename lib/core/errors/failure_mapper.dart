import 'package:dio/dio.dart';

import '../session/session_events.dart';
import 'app_failure.dart';

/// Converts transport and HTTP failures into [AppFailure]. The only code that reads the gateway's error body.
///
/// Two envelopes are in use: `{ code, message, requestId, details: { fields } }` (auth service) and
/// `{ ErrorCode, Message, errorIdentifier, errorDetails: { fields } }` (every other service). Both are read.
abstract final class FailureMapper {
  static AppFailure fromDio(DioException error) {
    return switch (error.type) {
      DioExceptionType.connectionTimeout || DioExceptionType.transformTimeout =>
        _transport(FailureKind.timeout, 'The server took too long to answer.'),
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout => _transport(
        FailureKind.timeout,
        'The server took too long to answer.',
        uncertain: true,
      ),
      DioExceptionType.connectionError => _transport(
        FailureKind.network,
        'No connection to the server. Check your network and try again.',
      ),
      DioExceptionType.badCertificate => _transport(
        FailureKind.network,
        'The secure connection to the server could not be verified.',
      ),
      DioExceptionType.cancel => const AppFailure(
        kind: FailureKind.cancelled,
        message: 'The request was cancelled.',
      ),
      DioExceptionType.unknown => _transport(
        FailureKind.network,
        'The connection to the server was lost. Check your network and try again.',
        uncertain: true,
      ),
      DioExceptionType.badResponse =>
        error.response == null
            ? _transport(
                FailureKind.network,
                'No response from the server.',
                uncertain: true,
              )
            : _fromResponse(error.response!),
    };
  }

  /// The error code of a response body, for interceptors that must branch on it.
  static String? errorCodeOf(Object? body) => _Envelope.of(body).code;

  static AppFailure _transport(
    FailureKind kind,
    String message, {
    bool uncertain = false,
  }) {
    return AppFailure(kind: kind, message: message, uncertain: uncertain);
  }

  static AppFailure _fromResponse(Response<dynamic> response) {
    final status = response.statusCode ?? 0;
    final envelope = _Envelope.of(response.data);
    final requestId =
        response.headers.value('x-request-id') ?? envelope.requestId;
    final code = envelope.code;
    final serverMessage = envelope.message;

    AppFailure build(
      FailureKind kind,
      String fallback, {
      Duration? retryAfter,
    }) {
      return AppFailure(
        kind: kind,
        message: serverMessage ?? fallback,
        statusCode: status,
        code: code,
        requestId: requestId,
        fields: envelope.fields,
        retryAfter: retryAfter,
        details: envelope.details,
      );
    }

    return switch (status) {
      400 || 422 => build(FailureKind.validation, 'Some fields are invalid.'),
      401 when code == 'REAUTHENTICATION_REQUIRED' => build(
        FailureKind.reauthenticationRequired,
        'Sign in again to continue this action.',
      ),
      401 when sessionEndReasonFor(code) != null => build(
        FailureKind.sessionEnded,
        'Your session has ended. Sign in again.',
      ),
      401 => build(
        FailureKind.unauthorized,
        'Your session is no longer valid. Sign in again.',
      ),
      403 => build(
        FailureKind.forbidden,
        'You do not have permission for this action.',
      ),
      404 => build(FailureKind.notFound, 'The requested item was not found.'),
      409 => build(
        FailureKind.conflict,
        'This conflicts with the current state of the item.',
      ),
      423 => build(FailureKind.locked, 'This item is temporarily locked.'),
      429 => build(
        FailureKind.rateLimited,
        'Too many requests. Try again later.',
        retryAfter: _retryAfter(response),
      ),
      // A proxy that cannot reach the Gateway answers in its own shape; it is a network problem, not a server error.
      502 when code == 'gateway_unreachable' => AppFailure(
        kind: FailureKind.network,
        message:
            'No connection to the server. Check your network and try again.',
        statusCode: status,
        code: code,
        requestId: requestId,
      ),
      503 when code == 'GATEWAY-007' || code == 'maintenance' => build(
        FailureKind.maintenance,
        'The service is under maintenance.',
      ),
      503 => build(
        FailureKind.serviceUnavailable,
        'This service is temporarily unavailable.',
      ),
      >= 500 => build(
        FailureKind.server,
        'The server could not complete the request.',
      ),
      _ => build(FailureKind.unknown, 'The request failed.'),
    };
  }

  static Duration? _retryAfter(Response<dynamic> response) {
    final seconds = int.tryParse(response.headers.value('retry-after') ?? '');
    return seconds == null ? null : Duration(seconds: seconds);
  }
}

/// The fields of an error body, read from either envelope. Missing fields stay null.
class _Envelope {
  const _Envelope({
    this.code,
    this.message,
    this.requestId,
    this.fields = const {},
    this.details = const {},
  });

  final String? code;
  final String? message;
  final String? requestId;
  final Map<String, String> fields;
  final Map<String, Object?> details;

  static _Envelope of(Object? body) {
    if (body is! Map) {
      return const _Envelope();
    }
    final code = _text(body['code']) ?? _text(body['ErrorCode']);
    final details = body['details'] ?? body['errorDetails'];
    // Some 400s carry `errorDetails: {errors: ["…"]}` instead of per-field messages.
    final firstError = details is Map && details['errors'] is List
        ? (details['errors'] as List).map(_text).whereType<String>().firstOrNull
        : null;
    final message =
        _text(body['message']) ?? _text(body['Message']) ?? firstError;
    final identifier = _text(body['errorIdentifier']);
    final requestId =
        _text(body['requestId']) ?? identifier?.split('RI_X_').last;
    return _Envelope(
      code: code,
      message: message,
      requestId: requestId,
      fields: _fieldsOf(details),
      details: _scalarsOf(details),
    );
  }

  /// The scalar entries of the details object; lists and nested objects are left out.
  static Map<String, Object?> _scalarsOf(Object? details) {
    if (details is! Map) {
      return const {};
    }
    return {
      for (final entry in details.entries)
        if (entry.value is String || entry.value is num || entry.value is bool)
          entry.key.toString(): entry.value,
    };
  }

  static String? _text(Object? value) {
    if (value is String && value.trim().isNotEmpty) {
      return value;
    }
    return null;
  }

  static Map<String, String> _fieldsOf(Object? details) {
    if (details is! Map) {
      return const {};
    }
    final list = details['fields'];
    if (list is List) {
      return {
        for (final item in list)
          if (item is Map && _text(item['field']) != null)
            _text(item['field'])!: _text(item['message']) ?? '',
      };
    }
    if (list is Map) {
      return {
        for (final entry in list.entries)
          if (entry.value is String)
            entry.key.toString(): entry.value as String,
      };
    }
    return const {};
  }
}
