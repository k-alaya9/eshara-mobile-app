import 'package:dio/dio.dart';
import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/core/errors/failure_mapper.dart';
import 'package:flutter_test/flutter_test.dart';

DioException _http(
  int status, {
  Object? body,
  Map<String, List<String>> headers = const {},
}) {
  final options = RequestOptions(path: '/x');
  return DioException.badResponse(
    statusCode: status,
    requestOptions: options,
    response: Response<Object?>(
      requestOptions: options,
      statusCode: status,
      data: body,
      headers: Headers.fromMap(headers),
    ),
  );
}

void main() {
  group('HTTP status mapping', () {
    final cases = <int, FailureKind>{
      400: FailureKind.validation,
      401: FailureKind.unauthorized,
      403: FailureKind.forbidden,
      404: FailureKind.notFound,
      409: FailureKind.conflict,
      422: FailureKind.validation,
      423: FailureKind.locked,
      429: FailureKind.rateLimited,
      500: FailureKind.server,
      502: FailureKind.server,
      503: FailureKind.serviceUnavailable,
    };
    for (final entry in cases.entries) {
      test('${entry.key} maps to ${entry.value.name}', () {
        expect(FailureMapper.fromDio(_http(entry.key)).kind, entry.value);
      });
    }

    test('503 with the maintenance code is maintenance', () {
      final failure = FailureMapper.fromDio(
        _http(503, body: {'code': 'maintenance'}),
      );
      expect(failure.kind, FailureKind.maintenance);
    });

    test('503 GATEWAY-007 (maintenance mode) is maintenance', () {
      final failure = FailureMapper.fromDio(
        _http(503, body: {'ErrorCode': 'GATEWAY-007', 'Message': 'm'}),
      );
      expect(failure.kind, FailureKind.maintenance);
      expect(failure.code, 'GATEWAY-007');
    });

    test('a proxy 502 gateway_unreachable is a network failure', () {
      final failure = FailureMapper.fromDio(
        _http(502, body: {'code': 'gateway_unreachable'}),
      );
      expect(failure.kind, FailureKind.network);
    });

    test('401 GATEWAY-001 and UA000 end the session; GATEWAY-002 does not', () {
      for (final code in ['GATEWAY-001', 'UA000']) {
        expect(
          FailureMapper.fromDio(_http(401, body: {'ErrorCode': code})).kind,
          FailureKind.sessionEnded,
        );
      }
      expect(
        FailureMapper.fromDio(_http(401, body: {'ErrorCode': 'GATEWAY-002'}))
            .kind,
        FailureKind.unauthorized,
      );
    });

    test('a 400 with errorDetails.errors shows the first error', () {
      final failure = FailureMapper.fromDio(
        _http(
          400,
          body: {
            'ErrorCode': 'BR000',
            'errorDetails': {
              'errors': ['password must not be blank'],
            },
          },
        ),
      );
      expect(failure.message, 'password must not be blank');
    });

    test('login refusals keep their codes: U403 disabled, U423 locked', () {
      final disabled = FailureMapper.fromDio(
        _http(403, body: {'ErrorCode': 'U403'}),
      );
      final locked = FailureMapper.fromDio(
        _http(423, body: {'ErrorCode': 'U423'}),
      );
      expect((disabled.kind, disabled.code), (FailureKind.forbidden, 'U403'));
      expect((locked.kind, locked.code), (FailureKind.locked, 'U423'));
    });

    test('401 with a session-end code is sessionEnded, and REAUTHENTICATION_REQUIRED is its own kind', () {
      expect(
        FailureMapper.fromDio(_http(401, body: {'code': 'session_revoked'}))
            .kind,
        FailureKind.sessionEnded,
      );
      expect(
        FailureMapper.fromDio(
          _http(401, body: {'code': 'REAUTHENTICATION_REQUIRED'}),
        ).kind,
        FailureKind.reauthenticationRequired,
      );
    });
  });

  test('reads the auth-service envelope and keeps the code', () {
    final failure = FailureMapper.fromDio(
      _http(
        409,
        body: {
          'code': 'INCIDENT_ALREADY_CLAIMED',
          'message': 'Claimed by someone else',
          'requestId': 'req-1',
        },
      ),
    );
    expect(failure.code, 'INCIDENT_ALREADY_CLAIMED');
    expect(failure.message, 'Claimed by someone else');
    expect(failure.requestId, 'req-1');
  });

  test('reads the common envelope with field errors', () {
    final failure = FailureMapper.fromDio(
      _http(
        400,
        body: {
          'ErrorCode': 'BR000',
          'Message': 'Invalid',
          'errorIdentifier': 'RI_X_abc',
          'errorDetails': {
            'fields': [
              {'field': 'plateNumber', 'message': 'required'},
            ],
          },
        },
      ),
    );
    expect(failure.code, 'BR000');
    expect(failure.requestId, 'abc');
    expect(failure.fields, {'plateNumber': 'required'});
  });

  test(
    'a malformed body still produces a failure with the default message',
    () {
      final failure = FailureMapper.fromDio(
        _http(500, body: 'not json at all'),
      );
      expect(failure.kind, FailureKind.server);
      expect(failure.message, 'The server could not complete the request.');
    },
  );

  test('Retry-After is read for rate limiting', () {
    final failure = FailureMapper.fromDio(
      _http(
        429,
        headers: {
          'retry-after': ['30'],
        },
      ),
    );
    expect(failure.retryAfter, const Duration(seconds: 30));
  });

  test('a timeout after the request was sent is uncertain; a failed connection is not', () {
    final options = RequestOptions(path: '/x');
    final afterSend = FailureMapper.fromDio(
      DioException(
        requestOptions: options,
        type: DioExceptionType.receiveTimeout,
      ),
    );
    final connect = FailureMapper.fromDio(
      DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      ),
    );
    expect(afterSend.kind, FailureKind.timeout);
    expect(afterSend.uncertain, isTrue);
    expect(connect.kind, FailureKind.network);
    expect(connect.uncertain, isFalse);
  });
}
