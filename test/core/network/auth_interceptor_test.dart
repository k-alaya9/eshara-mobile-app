import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/core/network/api_client.dart';
import 'package:fleet_platform_mobile/core/network/dio_factory.dart';
import 'package:fleet_platform_mobile/core/session/session_events.dart';
import 'package:fleet_platform_mobile/core/storage/token_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_http_adapter.dart';

/// The protected endpoint answers 401 for the old token and 200 for the new one; the refresh endpoint rotates tokens.
FakeHttpAdapter _gateway({
  int refreshStatus = 200,
  bool acceptNewToken = true,
}) {
  return FakeHttpAdapter((options, _) {
    if (options.path == '/auth/refresh') {
      return refreshStatus == 200
          ? jsonResponse(200, {'accessToken': 'new', 'refreshToken': 'r2'})
          : jsonResponse(refreshStatus, {
              'code': 'AUTH-001',
              'message': 'refused',
            });
    }
    final auth = options.headers['Authorization'];
    if (auth == 'Bearer new' && acceptNewToken) {
      return jsonResponse(200, {
        'content': [],
        'totalElements': 0,
        'number': 0,
        'size': 20,
        'totalPages': 0,
      });
    }
    return jsonResponse(401, {'code': 'UA000', 'message': 'expired'});
  });
}

void main() {
  late InMemoryTokenStorage tokens;
  late SessionEvents events;

  setUp(() {
    tokens = InMemoryTokenStorage(
      const AuthTokens(accessToken: 'old', refreshToken: 'r1'),
    );
    events = SessionEvents();
  });

  tearDown(() async {
    await events.dispose();
  });

  test('refreshes once after a 401 and retries the original request', () async {
    final adapter = _gateway();
    final client = ApiClient(
      ApiNetwork(
        baseUri: Uri.parse('https://gw.test'),
        tokens: tokens,
        sessionEvents: events,
        adapter: adapter,
      ).dio,
    );

    final body = await client.get(
      '/fleet-service/api/v1/vehicles',
      query: {'page': 0, 'size': 20},
    );

    expect(body, isA<Map<String, dynamic>>());
    expect(adapter.requestsTo('/auth/refresh'), hasLength(1));
    expect(adapter.requestsTo('/fleet-service/api/v1/vehicles'), hasLength(2));
    expect((await tokens.read())?.accessToken, 'new');
    expect((await tokens.read())?.refreshToken, 'r2');
  });

  test('parallel 401 responses share one refresh', () async {
    final adapter = _gateway();
    final client = ApiClient(
      ApiNetwork(
        baseUri: Uri.parse('https://gw.test'),
        tokens: tokens,
        sessionEvents: events,
        adapter: adapter,
      ).dio,
    );

    await Future.wait([
      client.get('/fleet-service/api/v1/vehicles'),
      client.get('/fleet-service/api/v1/drivers'),
      client.get('/dashboard/api/v1/dashboard/alerts'),
    ]);

    expect(adapter.requestsTo('/auth/refresh'), hasLength(1));
  });

  test(
    'a request flagged noAutoRetry refreshes the token but is never replayed',
    () async {
      final adapter = _gateway();
      final client = ApiClient(
        ApiNetwork(
          baseUri: Uri.parse('https://gw.test'),
          tokens: tokens,
          sessionEvents: events,
          adapter: adapter,
        ).dio,
      );

      final failure = await client
          .post(
            '/command-service/api/v1/vehicles/7/commands',
            body: {'commandType': 'ENGINE_STOP'},
            extra: {'noAutoRetry': true},
          )
          .then<Object?>((_) => null, onError: (Object error) => error);

      expect(failure, isA<AppFailure>());
      expect((failure as AppFailure).kind, FailureKind.unauthorized);
      expect(
        failure.code,
        'TOKEN_RENEWED',
        reason: 'a renewed session must not be reported as ended',
      );
      expect(
        adapter.requestsTo('/command-service/api/v1/vehicles/7/commands'),
        hasLength(1),
      );
      expect(adapter.requestsTo('/auth/refresh'), hasLength(1));
    },
  );

  test('a refused refresh ends the session and clears the tokens', () async {
    final adapter = _gateway(refreshStatus: 401);
    final client = ApiClient(
      ApiNetwork(
        baseUri: Uri.parse('https://gw.test'),
        tokens: tokens,
        sessionEvents: events,
        adapter: adapter,
      ).dio,
    );
    final ended = events.ended.first;

    await expectLater(
      client.get('/fleet-service/api/v1/vehicles'),
      throwsA(isA<AppFailure>()),
    );

    expect(await ended, SessionEndReason.session);
    expect(await tokens.read(), isNull);
  });

  test('an unavailable refresh keeps the session and does not retry', () async {
    final adapter = _gateway(refreshStatus: 503);
    final client = ApiClient(
      ApiNetwork(
        baseUri: Uri.parse('https://gw.test'),
        tokens: tokens,
        sessionEvents: events,
        adapter: adapter,
      ).dio,
    );

    await expectLater(
      client.get('/fleet-service/api/v1/vehicles'),
      throwsA(isA<AppFailure>()),
    );

    expect(adapter.requestsTo('/fleet-service/api/v1/vehicles'), hasLength(1));
    expect((await tokens.read())?.accessToken, 'old');
  });

  test(
    'a token that is still rejected after refresh fails once, without a loop',
    () async {
      final adapter = _gateway(acceptNewToken: false);
      final client = ApiClient(
        ApiNetwork(
          baseUri: Uri.parse('https://gw.test'),
          tokens: tokens,
          sessionEvents: events,
          adapter: adapter,
        ).dio,
      );

      await expectLater(
        client.get('/fleet-service/api/v1/vehicles'),
        throwsA(isA<AppFailure>()),
      );

      expect(adapter.requestsTo('/auth/refresh'), hasLength(1));
      expect(
        adapter.requestsTo('/fleet-service/api/v1/vehicles'),
        hasLength(2),
      );
    },
  );

  test('login is sent without a token and never triggers a refresh', () async {
    final adapter = FakeHttpAdapter(
      (options, _) =>
          jsonResponse(401, {'code': 'AUTH-001', 'message': 'bad password'}),
    );
    final client = ApiClient(
      ApiNetwork(
        baseUri: Uri.parse('https://gw.test'),
        tokens: tokens,
        sessionEvents: events,
        adapter: adapter,
      ).dio,
    );

    await expectLater(
      client.post(
        '/auth/login',
        body: {'loginValue': 'a@b.c', 'password': 'x'},
        extra: {'skipAuth': true},
      ),
      throwsA(
        isA<AppFailure>().having(
          (f) => f.kind,
          'kind',
          FailureKind.unauthorized,
        ),
      ),
    );

    expect(
      adapter.requests.single.headers.containsKey('Authorization'),
      isFalse,
    );
    expect(adapter.requestsTo('/auth/refresh'), isEmpty);
  });

  test(
    'GATEWAY-001 (invalid token) ends the session at once, without a refresh',
    () async {
      final adapter = FakeHttpAdapter(
        (_, _) => jsonResponse(401, {
          'ErrorCode': 'GATEWAY-001',
          'Message': 'The access token is invalid',
        }),
      );
      final ended = <SessionEndReason>[];
      final sub = events.ended.listen(ended.add);
      final client = ApiClient(
        ApiNetwork(
          baseUri: Uri.parse('https://gw.test'),
          tokens: tokens,
          sessionEvents: events,
          adapter: adapter,
        ).dio,
      );

      await expectLater(
        client.get('/fleet-service/api/v1/vehicles'),
        throwsA(
          isA<AppFailure>().having(
            (f) => f.kind,
            'kind',
            FailureKind.sessionEnded,
          ),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(adapter.requestsTo('/auth/refresh'), isEmpty);
      expect(await tokens.read(), isNull);
      expect(ended, [SessionEndReason.session]);
      await sub.cancel();
    },
  );

  test(
    'GATEWAY-002 (expired) refreshes and retries, storing the new lifetime',
    () async {
      final now = DateTime.utc(2026, 11, 9, 10);
      final adapter = FakeHttpAdapter((options, _) {
        if (options.path == '/auth/refresh') {
          return jsonResponse(200, {
            'accessToken': 'new',
            'refreshToken': 'r1',
            'expiresIn': 900,
          });
        }
        return options.headers['Authorization'] == 'Bearer new'
            ? jsonResponse(200, {})
            : jsonResponse(401, {'ErrorCode': 'GATEWAY-002'});
      });
      final client = ApiClient(
        ApiNetwork(
          baseUri: Uri.parse('https://gw.test'),
          tokens: tokens,
          sessionEvents: events,
          adapter: adapter,
          clock: () => now,
        ).dio,
      );

      await client.get('/fleet-service/api/v1/vehicles');

      final stored = await tokens.read();
      expect(stored?.accessToken, 'new');
      expect(
        stored?.renewAfter,
        now.add(const Duration(seconds: 720)),
        reason: '80 % of a 900 s lifetime',
      );
    },
  );

  test(
    'a token past 80 % of its lifetime is renewed before the request is sent',
    () async {
      final now = DateTime.utc(2026, 11, 9, 10);
      tokens = InMemoryTokenStorage(
        AuthTokens(
          accessToken: 'old',
          refreshToken: 'r1',
          renewAfter: now.subtract(const Duration(seconds: 1)),
        ),
      );
      final adapter = FakeHttpAdapter((options, _) {
        if (options.path == '/auth/refresh') {
          return jsonResponse(200, {
            'accessToken': 'new',
            'refreshToken': 'r1',
            'expiresIn': 900,
          });
        }
        return jsonResponse(200, {});
      });
      final client = ApiClient(
        ApiNetwork(
          baseUri: Uri.parse('https://gw.test'),
          tokens: tokens,
          sessionEvents: events,
          adapter: adapter,
          clock: () => now,
        ).dio,
      );

      await client.get('/fleet-service/api/v1/vehicles');

      expect(adapter.requests.map((r) => r.path), [
        '/auth/refresh',
        '/fleet-service/api/v1/vehicles',
      ]);
      expect(
        adapter
            .requestsTo('/fleet-service/api/v1/vehicles')
            .single
            .headers['Authorization'],
        'Bearer new',
      );
    },
  );

  test('every request carries the app language for server messages', () async {
    final adapter = FakeHttpAdapter((_, _) => jsonResponse(200, {}));
    final client = ApiClient(
      ApiNetwork(
        baseUri: Uri.parse('https://gw.test'),
        tokens: tokens,
        sessionEvents: events,
        adapter: adapter,
        language: () => 'en',
      ).dio,
    );

    await client.get('/fleet-service/api/v1/vehicles');

    expect(adapter.requests.single.headers['Accept-Language'], 'en');
  });
}
