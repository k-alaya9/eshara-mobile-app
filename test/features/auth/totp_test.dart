import 'dart:convert';

import 'package:fleet_platform_mobile/app/app_routes.dart';
import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/core/storage/token_storage.dart';
import 'package:fleet_platform_mobile/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:fleet_platform_mobile/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:fleet_platform_mobile/features/auth/data/repositories/mfa_repository_impl.dart';
import 'package:fleet_platform_mobile/features/auth/domain/entities/auth_session.dart';
import 'package:fleet_platform_mobile/features/auth/domain/entities/mfa.dart';
import 'package:fleet_platform_mobile/features/auth/domain/entities/sign_in_result.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';
import '../../support/fake_http_adapter.dart';
import '../../support/fake_mfa_repository.dart';
import '../../support/test_api.dart';

const _admin = AuthSession(
  user: AppUser(
    id: 'u1',
    companyId: '7',
    userType: 'TENANT',
    roles: {'COMPANY_ADMIN'},
  ),
  profile: UserProfile(firstName: 'مازن'),
);

const _svg =
    '<svg xmlns="http://www.w3.org/2000/svg" width="10" height="10"><rect width="10" height="10"/></svg>';

final _qr = 'data:image/svg+xml;base64,${base64.encode(utf8.encode(_svg))}';

void main() {
  group('data', dataTests);
  group('sign-in screens', signInScreenTests);
  group('security settings', settingsTests);
}

void dataTests() {
  AuthRepositoryImpl repositoryFor(
    FakeHttpAdapter adapter,
    InMemoryTokenStorage t,
  ) => AuthRepositoryImpl(
    remote: AuthRemoteDataSource(apiFor(adapter, tokens: t)),
    tokens: t,
    clock: () => DateTime.utc(2026, 11, 18, 17),
  );

  test('TOTP_SETUP carries the link, with the QR code decoded', () async {
    final adapter = FakeHttpAdapter(
      (_, _) => jsonResponse(200, {
        'verificationRequired': true,
        'method': 'TOTP_SETUP',
        'expiresIn': 600,
        'totpSetup': {
          'secret': 'K5WGS3TFOVZGK2LU',
          'otpauthUri': 'otpauth://totp/Eshara:a?secret=K5WGS3TFOVZGK2LU',
          'qrCode': _qr,
          'expiresIn': 600,
        },
      }),
    );
    final tokens = InMemoryTokenStorage();
    final result = await repositoryFor(adapter, tokens).signIn(
      identifier: 'admin@example.com',
      password: 'a-long-secret',
      verificationCode: ' 418205 ',
    ) as VerificationRequired;

    expect(result.method, VerificationMethod.totpSetup);
    expect(result.setup?.qrSvg, _svg);
    expect(result.setup?.groupedSecret, 'K5WG S3TF OVZG K2LU');
    expect(result.expiresAt, DateTime.utc(2026, 11, 18, 17, 10));
    expect(await tokens.read(), isNull);
    expect((adapter.requests.single.data as Map)['verificationCode'], '418205');
  });

  test('TOTP has no expiry; a recovery code is sent alone; recovery codes come with the tokens', () async {
    var call = 0;
    final adapter = FakeHttpAdapter((options, _) {
      switch (options.path) {
        case '/auth/login':
          call++;
          return call == 1
              ? jsonResponse(200, {
                  'verificationRequired': true,
                  'method': 'TOTP',
                })
              : jsonResponse(200, {
                  'accessToken': 'a1',
                  'refreshToken': 'r1',
                  'recoveryCodes': ['7KQ2M-XH4PD', 'R9TZC-2WNJE'],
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
    final repository = repositoryFor(adapter, tokens);

    final first = await repository.signIn(
      identifier: 'a@b.co',
      password: 'p',
    ) as VerificationRequired;
    expect(first.method, VerificationMethod.totp);
    expect(first.expiresAt, isNull);

    final second = await repository.signIn(
      identifier: 'a@b.co',
      password: 'p',
      recoveryCode: '7kq2m xh4pd',
    ) as SignedIn;
    expect(second.recoveryCodes, ['7KQ2M-XH4PD', 'R9TZC-2WNJE']);
    expect(adapter.requestsTo('/auth/login').last.data, {
      'loginType': 'EMAIL',
      'loginValue': 'a@b.co',
      'password': 'p',
      'recoveryCode': '7kq2m xh4pd',
    });
    expect((await tokens.read())?.accessToken, 'a1');
  });

  test(
    'AUTH-028 keeps errorDetails.attemptsLeft; AUTH-029 its unlockAt',
    () async {
      var call = 0;
      final adapter = FakeHttpAdapter((_, _) {
        call++;
        return call == 1
            ? jsonResponse(400, {
                'ErrorCode': 'AUTH-028',
                'errorIdentifier': 'C_X_AUTH-028#RI_X_4f8c',
                'Message': 'wrong',
                'errorDetails': {'attemptsLeft': 3},
              })
            : jsonResponse(429, {
                'ErrorCode': 'AUTH-029',
                'Message': 'locked',
                'errorDetails': {'unlockAt': '2026-11-18T17:55:00Z'},
              });
      });
      final repository = repositoryFor(adapter, InMemoryTokenStorage());

      Future<AppFailure> failureOf() async {
        try {
          await repository.signIn(
            identifier: 'a@b.co',
            password: 'p',
            verificationCode: '000000',
          );
        } on AppFailure catch (failure) {
          return failure;
        }
        fail('no failure');
      }

      final wrong = await failureOf();
      expect(wrong.code, 'AUTH-028');
      expect(wrong.attemptsLeft, 3);
      expect(wrong.requestId, '4f8c');
      final locked = await failureOf();
      expect(locked.code, 'AUTH-029');
      expect(locked.unlockAt, DateTime.utc(2026, 11, 18, 17, 55));
    },
  );

  test('settings calls: status, setup with the current code, confirm, disable, new codes', () async {
    final adapter = FakeHttpAdapter((options, _) {
      switch (options.path) {
        case '/auth/mfa':
          return jsonResponse(200, {
            'totpEnabled': true,
            'enabledAt': '2026-11-18T17:40:12Z',
            'recoveryCodesLeft': 2,
            'required': true,
            'setupPending': false,
          });
        case '/auth/mfa/totp/setup':
          return jsonResponse(200, {
            'secret': 'K5WG',
            'otpauthUri': 'otpauth://totp/x',
            'qrCode': _qr,
            'expiresIn': 600,
          });
        case '/auth/mfa/totp/confirm':
        case '/auth/mfa/recovery-codes':
          return jsonResponse(200, {
            'recoveryCodes': ['7KQ2M-XH4PD'],
          });
        case '/auth/mfa/totp/disable':
          return jsonResponse(204);
      }
      return jsonResponse(404);
    });
    final repository = MfaRepositoryImpl(
      remote: AuthRemoteDataSource(apiFor(adapter)),
      clock: () => DateTime.utc(2026, 11, 18, 17),
    );

    final status = await repository.status();
    expect(status.totpEnabled, isTrue);
    expect(status.required, isTrue);
    expect(status.recoveryCodesLow, isTrue);
    expect(status.enabledAt, DateTime.utc(2026, 11, 18, 17, 40, 12));

    final setup = await repository.startSetup(
      password: 'pw',
      factor: const SecondFactor.totp('507261'),
    );
    expect(setup.qrSvg, _svg);
    expect(adapter.requestsTo('/auth/mfa/totp/setup').single.data, {
      'password': 'pw',
      'totpCode': '507261',
    });
    expect(await repository.confirmSetup('284913'), ['7KQ2M-XH4PD']);
    await repository.disable(
      password: 'pw',
      factor: const SecondFactor.recovery('7KQ2M-XH4PD'),
    );
    expect(adapter.requestsTo('/auth/mfa/totp/disable').single.data, {
      'password': 'pw',
      'recoveryCode': '7KQ2M-XH4PD',
    });
    expect(
      await repository.regenerateRecoveryCodes(
        const SecondFactor.totp('507261'),
      ),
      ['7KQ2M-XH4PD'],
    );
  });
}

void signInScreenTests() {
  late AppHarness harness;

  setUp(() {
    harness = AppHarness()..home = FakeHomeRepository(designSnapshot);
    harness.register();
    harness.authRepository.nextSession = _admin;
  });

  Future<void> submitPassword(WidgetTester tester) async {
    AppHarness.phoneScreen(tester);
    await tester.pumpWidget(harness.app(route: routes.login));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('login.email')),
      'mazen@sham-transport.sy',
    );
    await tester.enterText(find.byKey(const Key('login.password')), 'secret');
    await tester.tap(find.byKey(const Key('login.submit')));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'first admin sign-in: e-mailed code, then the link, then the recovery codes once, then home',
    (tester) async {
      harness.authRepository.onSignIn = (code, _) async => switch (code) {
        null => VerificationRequired(
          DateTime.now().toUtc().add(const Duration(minutes: 5)),
        ),
        '418205' => VerificationRequired(
          DateTime.now().toUtc().add(const Duration(minutes: 10)),
          method: VerificationMethod.totpSetup,
          setup: fakeSetup(),
        ),
        '284913' => const SignedIn(_admin, recoveryCodes: fakeRecoveryCodes),
        _ => throw const AppFailure(
          kind: FailureKind.validation,
          message: 'wrong',
          code: 'AUTH-028',
          details: {'attemptsLeft': 4},
        ),
      };
      await submitPassword(tester);
      expect(currentRoute(), AppRoutes.verifyCode);

      await tester.enterText(find.byKey(const Key('verify.code')), '418205');
      await tester.pumpAndSettle();
      expect(currentRoute(), AppRoutes.totpSetup);
      expect(find.text('ربط تطبيق المصادقة'), findsOneWidget);
      expect(
        find.text('K5WG S3TF OVZG K2LU MFXG IZLS ONSW G4TF'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('totp.openApp')), findsOneWidget);
      expect(find.textContaining('تنتهي مهلة الربط بعد'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('totp.code')), '111111');
      await tester.pumpAndSettle();
      expect(find.textContaining('المحاولات المتبقية: 4'), findsOneWidget);
      expect(currentRoute(), AppRoutes.totpSetup);

      await tester.enterText(find.byKey(const Key('totp.code')), '284913');
      await tester.pumpAndSettle();
      expect(currentRoute(), AppRoutes.recoveryCodes);
      expect(find.text('7KQ2M-XH4PD'), findsOneWidget);
      expect(harness.authRepository.codesReceived, [
        null,
        '418205',
        '111111',
        '284913',
      ]);

      // Continue only once the user says the codes are saved.
      await tester.tap(find.byKey(const Key('recovery.continue')));
      await tester.pumpAndSettle();
      expect(currentRoute(), AppRoutes.recoveryCodes);
      await tester.tap(find.byKey(const Key('recovery.saved')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('recovery.continue')));
      await tester.pumpAndSettle();
      expect(currentRoute(), routes.home);

      await AppHarness.dispose(tester);
    },
  );

  testWidgets('an expired link goes back to the form to start over', (
    tester,
  ) async {
    harness.authRepository.onSignIn = (code, _) async => code == null
        ? VerificationRequired(
            DateTime.now().toUtc().add(const Duration(minutes: 10)),
            method: VerificationMethod.totpSetup,
            setup: fakeSetup(),
          )
        : throw const AppFailure(
            kind: FailureKind.validation,
            message: 'gone',
            code: 'AUTH-030',
          );
    await submitPassword(tester);
    expect(currentRoute(), AppRoutes.totpSetup);

    await tester.enterText(find.byKey(const Key('totp.code')), '284913');
    await tester.pumpAndSettle();

    expect(currentRoute(), routes.login);
    expect(
      find.text('انتهت مهلة ربط التطبيق (10 دقائق). ابدأ من جديد.'),
      findsOneWidget,
    );

    await AppHarness.dispose(tester);
  });

  testWidgets(
    'TOTP: no e-mail and no countdown; a wrong code shows the attempts left; a lock disables the field',
    (tester) async {
      var locked = false;
      harness.authRepository.onSignIn = (code, _) async {
        if (code == null) {
          return const VerificationRequired(
            null,
            method: VerificationMethod.totp,
          );
        }
        if (locked) {
          throw AppFailure(
            kind: FailureKind.rateLimited,
            message: 'locked',
            statusCode: 429,
            code: 'AUTH-029',
            details: {
              'unlockAt': DateTime.now()
                  .toUtc()
                  .add(const Duration(minutes: 15))
                  .toIso8601String(),
            },
          );
        }
        locked = true;
        throw const AppFailure(
          kind: FailureKind.validation,
          message: 'wrong',
          statusCode: 400,
          code: 'AUTH-028',
          details: {'attemptsLeft': 1},
        );
      };
      await submitPassword(tester);

      expect(currentRoute(), AppRoutes.verifyCode);
      expect(find.text('رمز تطبيق المصادقة'), findsOneWidget);
      expect(find.textContaining('تنتهي صلاحية الرمز'), findsNothing);
      expect(find.byKey(const Key('verify.resend')), findsNothing);

      await tester.enterText(find.byKey(const Key('verify.code')), '123456');
      await tester.pumpAndSettle();
      expect(find.textContaining('المحاولات المتبقية: 1'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('verify.code')), '654321');
      await tester.pumpAndSettle();
      expect(find.textContaining('أُوقف الإدخال حتى الساعة'), findsOneWidget);
      final field = tester.widget<TextField>(
        find.byKey(const Key('verify.code')),
      );
      expect(field.enabled, isFalse);

      await AppHarness.dispose(tester);
    },
  );

  testWidgets(
    'lost phone: a recovery code signs in and the user is offered to link a new phone',
    (tester) async {
      harness.authRepository.onSignIn = (code, recovery) async {
        if (code == null && recovery == null) {
          return const VerificationRequired(
            null,
            method: VerificationMethod.totp,
          );
        }
        return const SignedIn(_admin);
      };
      await submitPassword(tester);

      await tester.tap(find.byKey(const Key('verify.toggleRecovery')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('verify.recovery')),
        '7KQ2M-XH4PD',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('verify.submit')));
      await tester.pumpAndSettle();

      expect(harness.authRepository.recoveryCodesReceived.last, '7KQ2M-XH4PD');
      expect(harness.authRepository.codesReceived.last, isNull);
      expect(find.text('دخلت برمز استرداد'), findsOneWidget);
      await tester.tap(find.byKey(const Key('recoveryUsed.later')));
      await tester.pumpAndSettle();
      expect(currentRoute(), routes.home);

      await AppHarness.dispose(tester);
    },
  );
}

void settingsTests() {
  late AppHarness harness;

  setUp(() {
    harness = AppHarness()..home = FakeHomeRepository(designSnapshot);
    harness.register();
    harness.signIn(managerSession());
  });

  Future<void> openSecurity(WidgetTester tester) async {
    AppHarness.phoneScreen(tester);
    await tester.pumpWidget(harness.app(route: AppRoutes.security));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'turning it on: password, the link, the first code, the recovery codes, then «on»',
    (tester) async {
      await openSecurity(tester);
      expect(find.text('غير مفعّل'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('mfa.enable')));
      await tester.tap(find.byKey(const Key('mfa.enable')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('mfa.code')), findsNothing);
      await tester.enterText(find.byKey(const Key('mfa.password')), 'pw');
      await tester.tap(find.byKey(const Key('mfa.submit')));
      await tester.pumpAndSettle();

      expect(harness.mfa.lastPassword, 'pw');
      expect(harness.mfa.lastFactor, isNull);
      expect(currentRoute(), AppRoutes.mfaSetup);

      await tester.enterText(find.byKey(const Key('totp.code')), '284913');
      await tester.pumpAndSettle();
      expect(currentRoute(), AppRoutes.recoveryCodes);

      await tester.tap(find.byKey(const Key('recovery.saved')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('recovery.continue')));
      await tester.pumpAndSettle();

      expect(currentRoute(), AppRoutes.security);
      expect(find.text('مفعّل'), findsOneWidget);
      expect(find.text('فُعّل تطبيق المصادقة.'), findsOneWidget);

      await AppHarness.dispose(tester);
    },
  );

  testWidgets('a required app has no «turn off»; low codes are flagged', (
    tester,
  ) async {
    harness.mfa.current = const MfaStatus(
      totpEnabled: true,
      recoveryCodesLeft: 2,
      required: true,
    );
    await openSecurity(tester);

    expect(find.byKey(const Key('mfa.disable')), findsNothing);
    expect(find.byKey(const Key('mfa.changePhone')), findsOneWidget);
    expect(find.byKey(const Key('mfa.codesLow')), findsOneWidget);
    expect(
      find.text('دورك يتطلب تطبيق المصادقة، فلا يمكن إيقافه.'),
      findsOneWidget,
    );

    await AppHarness.dispose(tester);
  });

  testWidgets(
    'turning it off needs the password and a code; a wrong password says so',
    (tester) async {
      harness.mfa.current = const MfaStatus(
        totpEnabled: true,
        recoveryCodesLeft: 9,
      );
      await openSecurity(tester);

      await tester.ensureVisible(find.byKey(const Key('mfa.disable')));
      await tester.tap(find.byKey(const Key('mfa.disable')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('mfa.password')), 'bad');
      await tester.enterText(find.byKey(const Key('mfa.code')), '507261');
      harness.mfa.nextFailure = const AppFailure(
        kind: FailureKind.validation,
        message: 'wrong',
        statusCode: 422,
        code: 'AUTH-024',
        details: {'attemptsLeft': 2},
      );
      await tester.tap(find.byKey(const Key('mfa.submit')));
      await tester.pumpAndSettle();
      expect(find.textContaining('المحاولات المتبقية: 2'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('mfa.password')), 'pw');
      await tester.enterText(find.byKey(const Key('mfa.code')), '507261');
      await tester.tap(find.byKey(const Key('mfa.submit')));
      await tester.pumpAndSettle();

      expect(harness.mfa.calls.where((c) => c == 'disable'), hasLength(2));
      expect(harness.mfa.lastFactor?.totpCode, '507261');
      expect(find.text('غير مفعّل'), findsOneWidget);
      expect(find.text('أُوقف تطبيق المصادقة.'), findsOneWidget);

      await AppHarness.dispose(tester);
    },
  );
}
