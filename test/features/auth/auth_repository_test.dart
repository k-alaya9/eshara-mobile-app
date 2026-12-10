import 'package:dio/dio.dart';
import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/core/storage/token_storage.dart';
import 'package:fleet_platform_mobile/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:fleet_platform_mobile/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:fleet_platform_mobile/features/auth/domain/entities/sign_in_result.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_http_adapter.dart';
import '../../support/test_api.dart';

void main() {
  group('two-step sign-in', verificationTests);
  test(
    'sign-in stores the tokens and builds the session from the server',
    () async {
      final adapter = FakeHttpAdapter((options, _) {
        switch (options.path) {
          case '/auth/login':
            return jsonResponse(200, {
              'accessToken': 'a1',
              'refreshToken': 'r1',
            });
          case '/authentication/profiles':
            return jsonResponse(200, {
              'personalInfo': {
                'completed': true,
                'editable': true,
                'info': {'firstName': 'Sara', 'lastName': 'Khalil'},
              },
            });
          case '/authentication/api/v1/me/permissions':
            return jsonResponse(200, {
              'userId': 'u1',
              'companyId': 9,
              'roles': ['FLEET_MANAGER'],
              'permissions': ['VEHICLE_READ'],
              'grants': [],
            });
        }
        return jsonResponse(404, {'code': 'RN000'});
      });
      final tokens = InMemoryTokenStorage();
      final repository = AuthRepositoryImpl(
        remote: AuthRemoteDataSource(apiFor(adapter, tokens: tokens)),
        tokens: tokens,
      );

      final session = (await repository.signIn(
        identifier: 'sara@example.com',
        password: 'a-long-secret',
      ) as SignedIn).session;

      expect(session.user.id, 'u1');
      expect(session.user.companyId, '9');
      expect(session.user.access.can('VEHICLE_READ'), isTrue);
      expect(session.user.access.can('TRIP_READ'), isFalse);
      expect(session.needsOnboarding, isFalse);
      expect(session.profile?.fullName, 'Sara Khalil');
      expect((await tokens.read())?.accessToken, 'a1');
      expect(adapter.requestsTo('/auth/login').single.data, {
        'loginType': 'EMAIL',
        'loginValue': 'sara@example.com',
        'password': 'a-long-secret',
      });
    },
  );

  test(
    'the e-mail comes from the profile, else from the permissions answer',
    () async {
      Map<String, Object?> info = {
        'firstName': 'Sara',
        'phone': '+963933507112',
      };
      final adapter = FakeHttpAdapter((options, _) {
        switch (options.path) {
          case '/authentication/profiles':
            return jsonResponse(200, {
              'personalInfo': {
                'completed': true,
                'editable': true,
                'info': info,
              },
            });
          case '/authentication/api/v1/me/permissions':
            return jsonResponse(200, {
              'userId': 'u1',
              'loginValue': 'sara@example.com',
              'roles': ['FLEET_MANAGER'],
              'permissions': [],
              'grants': [],
            });
        }
        return jsonResponse(404, {'code': 'RN000'});
      });
      final tokens = InMemoryTokenStorage();
      final repository = AuthRepositoryImpl(
        remote: AuthRemoteDataSource(apiFor(adapter, tokens: tokens)),
        tokens: tokens,
      );

      final fromPermissions = await repository.reloadSession();
      expect(fromPermissions.profile?.email, 'sara@example.com');
      expect(fromPermissions.profile?.phone, '+963933507112');

      info = {'firstName': 'Sara', 'email': 'sara.k@example.com'};
      final fromProfile = await repository.reloadSession();
      expect(fromProfile.profile?.email, 'sara.k@example.com');
    },
  );

  test('remember me off keeps the tokens in memory only; expiresIn sets the renewal time', () async {
    // The real clock: the HTTP stack renews a token past its renewal time, and this one must not be.
    final now = DateTime.now().toUtc();
    final adapter = FakeHttpAdapter((options, _) {
      switch (options.path) {
        case '/auth/login':
          return jsonResponse(200, {
            'accessToken': 'a1',
            'refreshToken': 'r1',
            'expiresIn': 900,
          });
        case '/authentication/profiles':
          return jsonResponse(200, {
            'personalInfo': {'completed': true, 'editable': true},
          });
      }
      return jsonResponse(200, {
        'userId': 'u1',
        'roles': ['COMPANY_ADMIN'],
      });
    });
    final tokens = InMemoryTokenStorage();
    final repository = AuthRepositoryImpl(
      remote: AuthRemoteDataSource(apiFor(adapter, tokens: tokens)),
      tokens: tokens,
      clock: () => now,
    );

    await repository.signIn(
      identifier: 'sara@example.com',
      password: 'a-long-secret',
      rememberMe: false,
    );

    expect(tokens.persistent, isFalse);
    expect(
      (await tokens.read())?.renewAfter,
      now.add(const Duration(seconds: 720)),
    );
  });

  test(
    'an account that still needs activation is not asked for its permissions',
    () async {
      final adapter = FakeHttpAdapter((options, _) {
        if (options.path == '/auth/login') {
          return jsonResponse(200, {'accessToken': 'a1', 'refreshToken': 'r1'});
        }
        if (options.path == '/authentication/profiles') {
          return jsonResponse(200, {
            'personalInfo': {'editable': false, 'completed': false},
          });
        }
        return jsonResponse(403, {'code': 'ACCOUNT_INACTIVE'});
      });
      final tokens = InMemoryTokenStorage();
      final repository = AuthRepositoryImpl(
        remote: AuthRemoteDataSource(apiFor(adapter, tokens: tokens)),
        tokens: tokens,
      );

      final session = (await repository.signIn(
        identifier: '0944000000',
        password: 'a-long-secret',
      ) as SignedIn).session;

      expect(session.activationRequired, isTrue);
      expect(
        adapter.requestsTo('/authentication/api/v1/me/permissions'),
        isEmpty,
      );
    },
  );

  test('wrong credentials surface as unauthorized and store nothing', () async {
    final adapter = FakeHttpAdapter(
      (_, _) =>
          jsonResponse(401, {'code': 'AUTH-001', 'message': 'Wrong password'}),
    );
    final tokens = InMemoryTokenStorage();
    final repository = AuthRepositoryImpl(
      remote: AuthRemoteDataSource(apiFor(adapter, tokens: tokens)),
      tokens: tokens,
    );

    await expectLater(
      repository.signIn(
        identifier: 'sara@example.com',
        password: 'wrong-password',
      ),
      throwsA(
        isA<AppFailure>()
            .having((f) => f.kind, 'kind', FailureKind.unauthorized)
            .having((f) => f.code, 'code', 'AUTH-001'),
      ),
    );
    expect(await tokens.read(), isNull);
  });

  test('a session the server ended is cleared on restore, so the app starts signed out', () async {
    final adapter = FakeHttpAdapter((options, _) {
      if (options.path == '/auth/refresh') {
        return jsonResponse(401, {'code': 'AUTH-001'});
      }
      return jsonResponse(401, {'code': 'session_expired'});
    });
    final tokens = InMemoryTokenStorage(
      const AuthTokens(accessToken: 'stale', refreshToken: 'stale-r'),
    );
    final repository = AuthRepositoryImpl(
      remote: AuthRemoteDataSource(apiFor(adapter, tokens: tokens)),
      tokens: tokens,
    );

    expect(await repository.restoreSession(), isNull);
    expect(await tokens.read(), isNull);
  });

  test(
    'a network failure on restore keeps the tokens so a retry can succeed',
    () async {
      final adapter = FakeHttpAdapter((options, _) {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        );
      });
      final tokens = InMemoryTokenStorage(
        const AuthTokens(accessToken: 'kept', refreshToken: 'r'),
      );
      final repository = AuthRepositoryImpl(
        remote: AuthRemoteDataSource(apiFor(adapter, tokens: tokens)),
        tokens: tokens,
      );

      await expectLater(
        repository.restoreSession(),
        throwsA(isA<AppFailure>()),
      );
      expect((await tokens.read())?.accessToken, 'kept');
    },
  );
}

void verificationTests() {
  test('company admin: the first answer asks for the e-mailed code and stores nothing', () async {
    final now = DateTime.utc(2026, 11, 10, 9);
    final adapter = FakeHttpAdapter(
      (_, _) =>
          jsonResponse(200, {'verificationRequired': true, 'expiresIn': 300}),
    );
    final tokens = InMemoryTokenStorage();
    final repository = AuthRepositoryImpl(
      remote: AuthRemoteDataSource(apiFor(adapter, tokens: tokens)),
      tokens: tokens,
      clock: () => now,
    );

    final result = await repository.signIn(
      identifier: 'admin@example.com',
      password: 'a-long-secret',
    );

    expect(result, isA<VerificationRequired>());
    expect(
      (result as VerificationRequired).expiresAt,
      now.add(const Duration(seconds: 300)),
    );
    expect(await tokens.read(), isNull);
    expect(
      (adapter.requests.single.data as Map).containsKey('verificationCode'),
      isFalse,
    );
  });

  test('the second call repeats the sign-in with the trimmed code and stores the tokens', () async {
    final adapter = FakeHttpAdapter((options, _) {
      switch (options.path) {
        case '/auth/login':
          return jsonResponse(200, {
            'accessToken': 'a1',
            'refreshToken': 'r1',
            'expiresIn': 900,
          });
        case '/authentication/profiles':
          return jsonResponse(200, {
            'personalInfo': {'completed': true, 'editable': true},
          });
      }
      return jsonResponse(200, {
        'userId': 'u1',
        'companyId': 7,
        'userType': 'TENANT',
        'roles': ['COMPANY_ADMIN'],
      });
    });
    final tokens = InMemoryTokenStorage();
    final repository = AuthRepositoryImpl(
      remote: AuthRemoteDataSource(apiFor(adapter, tokens: tokens)),
      tokens: tokens,
    );

    final result = await repository.signIn(
      identifier: 'admin@example.com',
      password: 'a-long-secret',
      verificationCode: ' 123456 ',
    );

    expect(result, isA<SignedIn>());
    expect((await tokens.read())?.accessToken, 'a1');
    expect(adapter.requestsTo('/auth/login').single.data, {
      'loginType': 'EMAIL',
      'loginValue': 'admin@example.com',
      'password': 'a-long-secret',
      'verificationCode': '123456',
    });
  });

  test('after the code, the profile goes with the new token and every request says Source: API', () async {
    final adapter = FakeHttpAdapter((options, _) {
      switch (options.path) {
        case '/auth/login':
          return jsonResponse(200, {
            'accessToken': 'a1',
            'refreshToken': 'r1',
            'expiresIn': 900,
          });
        case '/authentication/profiles':
          return jsonResponse(200, {
            'personalInfo': {'completed': true, 'editable': true},
          });
      }
      return jsonResponse(200, {
        'userId': 'u1',
        'companyId': 7,
        'roles': ['COMPANY_ADMIN'],
      });
    });
    final tokens = InMemoryTokenStorage();
    final repository = AuthRepositoryImpl(
      remote: AuthRemoteDataSource(apiFor(adapter, tokens: tokens)),
      tokens: tokens,
    );

    await repository.signIn(
      identifier: 'admin@example.com',
      password: 'a-long-secret',
      verificationCode: '123456',
    );

    final profile = adapter.requestsTo('/authentication/profiles').single;
    expect(profile.headers['Authorization'], 'Bearer a1');
    // The app identifies itself as `API` (the team's choice; the web leaves it to the Gateway, which adds `WEB`).
    for (final request in adapter.requests) {
      expect(request.headers['Source'], 'API', reason: request.path);
    }
  });

  test(
    'a wrong, used or expired code is AUTH-021 and stores nothing',
    () async {
      final adapter = FakeHttpAdapter(
        (_, _) => jsonResponse(400, {
          'ErrorCode': 'AUTH-021',
          'Message': 'The verification code is invalid',
        }),
      );
      final tokens = InMemoryTokenStorage();
      final repository = AuthRepositoryImpl(
        remote: AuthRemoteDataSource(apiFor(adapter, tokens: tokens)),
        tokens: tokens,
      );

      await expectLater(
        repository.signIn(
          identifier: 'admin@example.com',
          password: 'a-long-secret',
          verificationCode: '000000',
        ),
        throwsA(isA<AppFailure>().having((f) => f.code, 'code', 'AUTH-021')),
      );
      expect(await tokens.read(), isNull);
    },
  );
}
