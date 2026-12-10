import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/features/auth/domain/entities/auth_session.dart';
import 'package:fleet_platform_mobile/features/auth/domain/entities/sign_in_result.dart';
import 'package:fleet_platform_mobile/features/auth/domain/repositories/auth_repository.dart';

/// An [AuthRepository] scripted by the test. Nothing leaves the process.
class FakeAuthRepository implements AuthRepository {
  AuthSession? nextSession;
  AppFailure? nextFailure;
  AuthSession? restored;
  AppFailure? restoreFailure;
  bool? lastRememberMe;

  /// When set, a call without a code answers [VerificationRequired] until this code is sent.
  String? expectedCode;
  final List<String?> codesReceived = [];
  final List<String?> recoveryCodesReceived = [];

  /// When set, answers every sign-in instead of [expectedCode] (the authenticator steps).
  Future<SignInResult> Function(String? code, String? recoveryCode)? onSignIn;
  int signOutCalls = 0;
  final List<String> resetRequests = [];
  AppFailure? resetFailure;
  ({String loginValue, String code, String password})? lastReset;

  @override
  Future<SignInResult> signIn({
    required String identifier,
    required String password,
    bool rememberMe = true,
    String? verificationCode,
    String? recoveryCode,
  }) async {
    lastRememberMe = rememberMe;
    codesReceived.add(verificationCode);
    recoveryCodesReceived.add(recoveryCode);
    final failure = nextFailure;
    if (failure != null) {
      throw failure;
    }
    final handler = onSignIn;
    if (handler != null) {
      return handler(verificationCode, recoveryCode);
    }
    final expected = expectedCode;
    if (expected != null) {
      if (verificationCode == null) {
        return VerificationRequired(
          DateTime.now().toUtc().add(const Duration(seconds: 300)),
        );
      }
      if (verificationCode != expected) {
        throw const AppFailure(
          kind: FailureKind.validation,
          message: 'wrong code',
          statusCode: 400,
          code: 'AUTH-021',
        );
      }
    }
    return SignedIn(nextSession!);
  }

  @override
  Future<AuthSession?> restoreSession() async {
    final failure = restoreFailure;
    if (failure != null) {
      throw failure;
    }
    return restored;
  }

  @override
  Future<AuthSession> reloadSession() async {
    if (reloadFailure case final failure?) {
      throw failure;
    }
    final session = nextSession ?? reloaded;
    if (session == null) {
      throw const AppFailure(kind: FailureKind.network, message: 'offline');
    }
    return session;
  }

  /// What [reloadSession] answers when [nextSession] is not set (the harness sets it on sign-in).
  AuthSession? reloaded;
  AppFailure? reloadFailure;
  final List<ProfileInput> profileUpdates = [];
  AppFailure? updateFailure;
  final List<({String current, String next})> passwordChanges = [];
  AppFailure? passwordFailure;

  @override
  Future<void> signOut() async => signOutCalls++;

  int signOutEverywhereCalls = 0;
  AppFailure? signOutEverywhereFailure;

  @override
  Future<void> signOutEverywhere() async {
    signOutEverywhereCalls++;
    if (signOutEverywhereFailure case final failure?) {
      throw failure;
    }
  }

  @override
  Future<AuthSession> completeProfile(ProfileInput input) async => nextSession!;

  @override
  Future<AuthSession> updateProfile(ProfileInput input) async {
    profileUpdates.add(input);
    if (updateFailure case final failure?) {
      throw failure;
    }
    final base = nextSession ?? reloaded!;
    final old = base.profile;
    final updated = AuthSession(
      user: base.user,
      profile: UserProfile(
        firstName: input.firstName,
        lastName: input.lastName,
        phone: input.phone,
        completed: true,
        email: old?.email,
      ),
    );
    reloaded = updated;
    return updated;
  }

  @override
  Future<AuthSession> activateAccount(String code) async => nextSession!;

  @override
  Future<void> resendActivationCode() async {}

  @override
  Future<void> requestPasswordReset(String loginValue) async {
    resetRequests.add(loginValue);
    final failure = resetFailure;
    if (failure != null) {
      throw failure;
    }
  }

  @override
  Future<void> resetPassword({
    required String loginValue,
    required String resetCode,
    required String newPassword,
  }) async {
    lastReset = (
      loginValue: loginValue,
      code: resetCode,
      password: newPassword,
    );
    final failure = resetFailure;
    if (failure != null) {
      throw failure;
    }
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    passwordChanges.add((current: currentPassword, next: newPassword));
    if (passwordFailure case final failure?) {
      throw failure;
    }
  }
}
