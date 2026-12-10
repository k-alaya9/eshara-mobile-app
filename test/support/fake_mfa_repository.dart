import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/features/auth/domain/entities/mfa.dart';
import 'package:fleet_platform_mobile/features/auth/domain/repositories/mfa_repository.dart';

/// Ten codes in the server's shape.
const fakeRecoveryCodes = [
  '7KQ2M-XH4PD',
  'R9TZC-2WNJE',
  'M3HVA-8KQLS',
  'P4WQX-7HD2M',
  'Z8LKC-3NRTV',
  'B6YHJ-9QWEF',
  'T2MXS-5KCLP',
  'G7DFN-4RZQA',
  'H5VBW-1PLXK',
  'C9NTR-6JMSE',
];

TotpSetup fakeSetup({Duration lasts = const Duration(minutes: 10)}) =>
    TotpSetup(
      secret: 'K5WGS3TFOVZGK2LUMFXGIZLSONSWG4TF',
      otpauthUri: 'otpauth://totp/Eshara:admin%40example.com?secret=K5WGS3TFOVZGK2LUMFXGIZLSONSWG4TF&issuer=Eshara',
      expiresAt: DateTime.now().toUtc().add(lasts),
    );

/// An [MfaRepository] scripted by the test.
class FakeMfaRepository implements MfaRepository {
  MfaStatus current = const MfaStatus(totpEnabled: false);
  AppFailure? statusFailure;
  AppFailure? nextFailure;
  String confirmCode = '284913';
  final List<String> calls = [];
  SecondFactor? lastFactor;
  String? lastPassword;

  @override
  Future<MfaStatus> status() async {
    calls.add('status');
    if (statusFailure case final failure?) {
      throw failure;
    }
    return current;
  }

  void _fail() {
    final failure = nextFailure;
    if (failure != null) {
      nextFailure = null;
      throw failure;
    }
  }

  @override
  Future<TotpSetup> startSetup({
    required String password,
    SecondFactor? factor,
  }) async {
    calls.add('setup');
    lastPassword = password;
    lastFactor = factor;
    _fail();
    return fakeSetup();
  }

  @override
  Future<List<String>> confirmSetup(String totpCode) async {
    calls.add('confirm');
    _fail();
    if (totpCode != confirmCode) {
      throw const AppFailure(
        kind: FailureKind.validation,
        message: 'wrong',
        statusCode: 400,
        code: 'AUTH-028',
        details: {'attemptsLeft': 4},
      );
    }
    current = MfaStatus(
      totpEnabled: true,
      enabledAt: DateTime.utc(2026, 11, 18, 17, 40),
      recoveryCodesLeft: 10,
      required: current.required,
    );
    return fakeRecoveryCodes;
  }

  @override
  Future<void> disable({
    required String password,
    required SecondFactor factor,
  }) async {
    calls.add('disable');
    lastPassword = password;
    lastFactor = factor;
    _fail();
    current = const MfaStatus(totpEnabled: false);
  }

  @override
  Future<List<String>> regenerateRecoveryCodes(SecondFactor factor) async {
    calls.add('codes');
    lastFactor = factor;
    _fail();
    return fakeRecoveryCodes;
  }
}
