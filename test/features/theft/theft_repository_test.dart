import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/core/storage/token_storage.dart';
import 'package:fleet_platform_mobile/features/theft/data/theft_repository_impl.dart';
import 'package:fleet_platform_mobile/features/theft/domain/theft.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_http_adapter.dart';
import '../../support/test_api.dart';

void main() {
  test(
    'the state is read with safe defaults (the verified «off» answer)',
    () async {
      final adapter = FakeHttpAdapter(
        (_, _) => jsonResponse(200, {
          'active': null,
          'canActivate': true,
          'openIncidents': [
            {
              'id': 12,
              'number': 'INC-2026-0012',
              'title': 'x',
              'type': 'THEFT',
            },
          ],
          'vehicle': {'id': 173, 'plate': 'P', 'online': true, 'companyId': 7},
        }),
      );
      final repository = TheftRepositoryImpl(
        api: apiFor(adapter),
        tokens: InMemoryTokenStorage(),
      );

      final state = await repository.state('173');

      expect(
        adapter.requests.single.path,
        '/fleet-service/api/v1/vehicles/173/theft',
      );
      expect(state.isActive, isFalse);
      expect(state.canActivate, isTrue);
      expect(state.canCancel, isFalse, reason: 'missing means not allowed');
      expect(state.openIncidents.single.number, 'INC-2026-0012');
      expect(state.vehicleOnline, isTrue);
    },
  );

  test('reauth goes with the current token, outside the refresh, and a 401 is a wrong password', () async {
    final tokens = InMemoryTokenStorage(
      const AuthTokens(accessToken: 'access', refreshToken: 'refresh'),
    );
    final adapter = FakeHttpAdapter(
      (_, _) => jsonResponse(401, {'ErrorCode': 'AUTH-001'}),
    );
    final repository = TheftRepositoryImpl(
      api: apiFor(adapter, tokens: tokens),
      tokens: tokens,
    );

    await expectLater(
      repository.reauthenticate(
        password: 'wrong',
        operation: 'theft.activate:173',
      ),
      throwsA(
        isA<AppFailure>().having(
          (f) => f.kind,
          'kind',
          FailureKind.unauthorized,
        ),
      ),
    );
    final request = adapter.requests.single;
    expect(request.path, '/auth/reauth');
    expect(request.headers['Authorization'], 'Bearer access');
    expect(request.data, {
      'password': 'wrong',
      'operation': 'theft.activate:173',
    });
    expect(adapter.requestsTo('/auth/refresh'), isEmpty);
    expect(await tokens.read(), isNotNull, reason: 'the session stays');
  });

  test(
    'activation sends the reason, the incident choice and X-Reauth-Token',
    () async {
      final adapter = FakeHttpAdapter((options, _) {
        if (options.path == '/auth/reauth') {
          return jsonResponse(200, {
            'reauthToken': 'one-time',
            'expiresIn': 300,
          });
        }
        return jsonResponse(200, {
          'incident': {'id': 91, 'number': 'INC-2026-0415'},
          'linked': false,
          'since': '2026-11-10T10:00:00Z',
        });
      });
      final repository = TheftRepositoryImpl(
        api: apiFor(adapter),
        tokens: InMemoryTokenStorage(),
      );

      final token = await repository.reauthenticate(
        password: 'secret',
        operation: 'theft.activate:173',
      );
      final result = await repository.activate(
        '173',
        reason: TheftReason.driverReported,
        details: '  seen leaving  ',
        linkIncidentId: '12',
        reauth: token,
      );

      final post = adapter.requestsTo('/vehicles/173/theft').single;
      expect(post.method, 'POST');
      expect(post.headers['X-Reauth-Token'], 'one-time');
      expect(post.data, {
        'reason': 'driver_reported',
        'details': 'seen leaving',
        'incident': {'mode': 'link', 'incidentId': '12'},
      });
      expect(post.extra['noAutoRetry'], isTrue);
      expect(result.incidentNumber, 'INC-2026-0415');
      expect(token.toString(), isNot(contains('one-time')));
    },
  );

  test('cancel sends the reason, an empty note and the password', () async {
    final adapter = FakeHttpAdapter((_, _) => jsonResponse(200, {}));
    final repository = TheftRepositoryImpl(
      api: apiFor(adapter),
      tokens: InMemoryTokenStorage(),
    );

    await repository.cancel(
      '173',
      reason: TheftEndReason.falseReport,
      password: 'secret',
    );

    final post = adapter.requests.single;
    expect(post.path, '/fleet-service/api/v1/vehicles/173/theft/cancel');
    expect(post.data, {
      'reason': 'false_report',
      'note': '',
      'password': 'secret',
    });
  });
}
