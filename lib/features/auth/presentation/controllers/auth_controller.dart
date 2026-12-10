import 'dart:async';

import 'package:get/get.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/realtime/realtime_client.dart';
import '../../../../core/security/access_policy.dart';
import '../../../../core/session/session_events.dart';
import '../../../notifications/presentation/controllers/push_controller.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/mfa.dart';
import '../../domain/entities/mobile_access.dart';
import '../../domain/entities/sign_in_result.dart';
import '../../domain/repositories/auth_repository.dart';

/// Where a sign-in attempt ended.
enum SignInStep {
  signedIn,

  /// A second step is needed: [AuthController.verificationMethod] says which (an e-mailed code, an authenticator
  /// link, the authenticator's code) and [AuthController.verificationExpiresAt] until when.
  verificationRequired,

  /// See [AuthController.failure] or [AuthController.accessIssue].
  failed,
}

enum AuthStatus {
  /// Not restored yet. The app shows a splash state until [AuthController.restoreSession] finishes.
  unknown,
  restoring,
  authenticated,
  unauthenticated,

  /// Restoring or signing in failed for a reason other than the credentials (for example the network is down).
  /// The stored tokens are kept, so a retry can succeed.
  failed,
}

/// Session state of the app: sign-in, restoration, sign-out, and the server ending the session.
///
/// Permanent: one instance for the life of the app. Dependencies are resolved when first used, not in the
/// constructor, so a missing `API_BASE_URL` shows up as a [failure] instead of crashing at start-up.
class AuthController extends GetxController {
  AuthController({
    AuthRepository? repository,
    SessionEvents? sessionEvents,
    RealtimeClient? realtime,
  }) : _injectedRepository = repository,
       _injectedSessionEvents = sessionEvents,
       _injectedRealtime = realtime;

  final AuthRepository? _injectedRepository;
  final SessionEvents? _injectedSessionEvents;
  final RealtimeClient? _injectedRealtime;
  StreamSubscription<SessionEndReason>? _endedSubscription;

  AuthRepository get _repository =>
      _injectedRepository ?? Get.find<AuthRepository>();

  final status = AuthStatus.unknown.obs;
  final session = Rxn<AuthSession>();
  final failure = Rxn<AppFailure>();

  /// Why the last session ended on the server side. Null after a normal sign-out.
  final endReason = Rxn<SessionEndReason>();

  /// Why the last signed-in account was turned away by the app (wrong role, no company). Null otherwise.
  final accessIssue = Rxn<MobileAccessIssue>();

  /// True while a sign-in request is in flight. Disables the sign-in button.
  final busy = false.obs;

  /// When the e-mailed sign-in code or the pending authenticator link expires, while the second step is pending.
  /// Null otherwise, and for the authenticator's own code.
  final verificationExpiresAt = Rxn<DateTime>();

  /// The pending second step's method. Null when none is pending.
  final verificationMethod = Rxn<VerificationMethod>();

  /// The authenticator link to confirm, for [VerificationMethod.totpSetup]. Never logged.
  final totpSetup = Rxn<TotpSetup>();

  /// The recovery codes of the last sign-in that linked an authenticator app. Shown once, then [takeRecoveryCodes].
  List<String> _recoveryCodes = const [];

  AuthSession? get current => session.value;

  bool get isAuthenticated => status.value == AuthStatus.authenticated;

  /// Permissions of the signed-in user. Empty when signed out.
  AccessPolicy get access =>
      session.value?.user.access ?? const AccessPolicy.none();

  @override
  void onInit() {
    super.onInit();
    final events = _injectedSessionEvents ?? Get.find<SessionEvents>();
    _endedSubscription = events.ended.listen(_onSessionEnded);
  }

  @override
  void onClose() {
    _endedSubscription?.cancel();
    super.onClose();
  }

  Future<void> restoreSession() async {
    status.value = AuthStatus.restoring;
    failure.value = null;
    try {
      final restored = await _repository.restoreSession();
      if (restored == null) {
        _becomeSignedOut();
      } else if (!await _admit(restored)) {
        return;
      } else {
        _becomeAuthenticated(restored);
      }
    } on AppFailure catch (error) {
      failure.value = error;
      status.value = AuthStatus.failed;
    }
  }

  /// Validates the inputs locally, then signs in. Wrong credentials are reported in [failure]; an account the app is
  /// not for is signed out again and reported in [accessIssue]. With [verificationCode] it completes the second step;
  /// without it, while a step is pending, it asks for a new code.
  Future<SignInStep> signIn({
    required String identifier,
    required String password,
    bool rememberMe = true,
    String? verificationCode,
    String? recoveryCode,
  }) async {
    if (busy.value) {
      return SignInStep.failed;
    }
    if (identifier.trim().isEmpty || password.isEmpty) {
      failure.value = const AppFailure(
        kind: FailureKind.validation,
        message: 'Enter your e-mail or phone number and your password.',
      );
      return SignInStep.failed;
    }
    busy.value = true;
    failure.value = null;
    endReason.value = null;
    accessIssue.value = null;
    try {
      final result = await _repository.signIn(
        identifier: identifier,
        password: password,
        rememberMe: rememberMe,
        verificationCode: verificationCode,
        recoveryCode: recoveryCode,
      );
      switch (result) {
        case VerificationRequired(
          :final expiresAt,
          :final method,
          :final setup,
        ):
          verificationExpiresAt.value = expiresAt;
          verificationMethod.value = method;
          totpSetup.value = setup;
          return SignInStep.verificationRequired;
        case SignedIn(:final session, :final recoveryCodes):
          cancelVerification();
          _recoveryCodes = recoveryCodes;
          if (!await _admit(session)) {
            _recoveryCodes = const [];
            return SignInStep.failed;
          }
          _becomeAuthenticated(session);
          return SignInStep.signedIn;
      }
    } on AppFailure catch (error) {
      failure.value = error;
      if (error.kind == FailureKind.unauthorized) {
        _becomeSignedOut();
      }
      return SignInStep.failed;
    } finally {
      busy.value = false;
    }
  }

  /// Leaves the second step (back to the sign-in form). The server needs no call: an unused code or link expires,
  /// and the next sign-in starts over.
  void cancelVerification() {
    verificationExpiresAt.value = null;
    verificationMethod.value = null;
    totpSetup.value = null;
  }

  /// The recovery codes of the sign-in that just linked an authenticator app, handed out once.
  List<String> takeRecoveryCodes() {
    final codes = _recoveryCodes;
    _recoveryCodes = const [];
    return codes;
  }

  /// Replaces the session after an account, profile or password change.
  void applySession(AuthSession updated) => _becomeAuthenticated(updated);

  /// Reloads permissions and profile from the server, for example after an administrator changed them.
  Future<void> refreshSession() async {
    try {
      _becomeAuthenticated(await _repository.reloadSession());
    } on AppFailure catch (error) {
      failure.value = error;
    }
  }

  Future<void> signOut() async {
    await _stopRealtime();
    // Before the session ends: removing the phone needs a valid token.
    if (Get.isRegistered<PushController>()) {
      await Get.find<PushController>().removeDevice();
    }
    await _repository.signOut();
    endReason.value = null;
    _becomeSignedOut();
  }

  /// Ends every session of the account, this one included. Throws the [AppFailure] when the server did not confirm;
  /// the user then stays signed in here and may try again.
  Future<void> signOutEverywhere() async {
    await _repository.signOutEverywhere();
    await _stopRealtime();
    endReason.value = null;
    _becomeSignedOut();
  }

  /// Clears the reason of the last session end once the user has seen it.
  void acknowledgeSessionEnd() => endReason.value = null;

  /// Keeps out accounts the app is not for. They are signed out on the server too, so no session is left behind.
  Future<bool> _admit(AuthSession candidate) async {
    final issue = MobileAccess.check(candidate);
    if (issue == null) {
      return true;
    }
    await _repository.signOut();
    accessIssue.value = issue;
    _becomeSignedOut();
    return false;
  }

  void _onSessionEnded(SessionEndReason reason) {
    unawaited(_stopRealtime());
    endReason.value = reason;
    _becomeSignedOut();
  }

  Future<void> _stopRealtime() async {
    final injected = _injectedRealtime;
    if (injected != null) {
      await injected.stop();
      return;
    }
    // Nothing to stop when the realtime link was never registered or its API was never configured.
    if (!Get.isRegistered<RealtimeClient>()) return;
    try {
      await Get.find<RealtimeClient>().stop();
    } on AppFailure {
      // The link could not be built (no API configured), so it cannot be connected either.
    }
  }

  void _becomeAuthenticated(AuthSession value) {
    session.value = value;
    status.value = AuthStatus.authenticated;
    failure.value = null;
  }

  void _becomeSignedOut() {
    _recoveryCodes = const [];
    session.value = null;
    status.value = AuthStatus.unauthenticated;
  }
}
