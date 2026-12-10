import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/app_routes.dart';
import '../../../../core/connectivity/connectivity_service.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/session/session_events.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../domain/entities/mfa.dart';
import '../../domain/entities/mobile_access.dart';
import '../pages/recovery_codes_page.dart';
import '../widgets/session_sheets.dart';
import '../widgets/totp_widgets.dart';
import 'auth_controller.dart';

/// Why a sign-in did not go through (M03 states).
enum LoginIssue {
  /// 401 `AUTH-001`: one message for a wrong e-mail or password, never which one (M03 rule 1).
  invalidCredentials,

  /// 403 `U403`.
  disabled,

  /// 423 `U423`.
  locked,
  offline,
  roleNotAllowed,
  noCompany,
  activationRequired,
  rateLimited,
  maintenance,

  /// 403 `AUTH-023`: the account has no e-mail address, so the sign-in code cannot be sent.
  noEmail,

  /// 400 `AUTH-030`, or the 10 minutes ran out on the device: the authenticator link is gone; sign in again.
  setupExpired,
  generic,
}

/// What is wrong on the code step (M04), from the backend's codes.
enum CodeIssue {
  /// Not six digits; caught before sending.
  format,

  /// 400 `AUTH-021`: wrong, used or expired.
  invalid,

  /// The code's lifetime (`expiresIn`) has passed on the device clock.
  expired,

  /// 429 `AUTH-022`: more than 10 codes in an hour.
  rateLimited,

  /// 400 `AUTH-028`: the authenticator's code or the recovery code is wrong or was just used. See
  /// [LoginController.attemptsLeft].
  wrongTotp,

  /// 429 `AUTH-029`: five wrong codes in a row; even the right one is refused until [LoginController.unlockAt].
  totpLocked,

  /// A recovery code that is empty or longer than 20 characters (the server's `BR000`); caught before sending.
  recoveryFormat,

  /// 500 `AUTH-033`: the account's authenticator settings cannot be read; a super admin must reset them.
  totpUnreadable,
  offline,
  generic,
}

/// Validation of the sign-in and reset forms. The messages live in the page.
enum FieldError { required, invalidEmail }

/// The sign-in form (M03). The session itself is [AuthController]'s; this holds the form and turns failures into
/// the screen's states.
class LoginController extends GetxController {
  LoginController({AuthController? auth, ConnectivityService? connectivity})
    : _injectedAuth = auth,
      _injectedConnectivity = connectivity;

  final AuthController? _injectedAuth;
  final ConnectivityService? _injectedConnectivity;

  AuthController get _auth => _injectedAuth ?? Get.find<AuthController>();
  ConnectivityService get _connectivity =>
      _injectedConnectivity ?? Get.find<ConnectivityService>();

  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final email = TextEditingController();
  final password = TextEditingController();
  final rememberMe = true.obs;
  final obscurePassword = true.obs;
  final emailError = Rxn<FieldError>();
  final passwordError = Rxn<FieldError>();
  final issue = Rxn<LoginIssue>();

  /// The server's request id of the last failure, shown as a reference for support.
  final reference = RxnString();

  /// The session ended on the server: the page opens the S14 sheet once.
  final sessionEnded = Rxn<SessionEndReason>();
  final passwordWasReset = false.obs;

  /// The second step (M04): the e-mailed code, the authenticator's code, or the first code of a new link.
  final code = TextEditingController();
  final codeIssue = Rxn<CodeIssue>();

  /// «فقدت هاتفي»: on the authenticator step, a recovery code is sent instead of the app's code.
  final useRecoveryCode = false.obs;
  final recoveryCode = TextEditingController();

  /// `errorDetails.attemptsLeft` of the last refused authenticator code.
  final attemptsLeft = RxnInt();

  /// `errorDetails.unlockAt` of 429 `AUTH-029`: the code field stays off until then.
  final unlockAt = Rxn<DateTime>();

  /// The second step's method; null when none is pending.
  VerificationMethod? get method => _auth.verificationMethod.value;

  /// The authenticator link of the [VerificationMethod.totpSetup] step.
  TotpSetup? get setup => _auth.totpSetup.value;

  /// True while one second-step page replaces another, so its pop does not drop the pending step.
  bool _switchingStep = false;

  /// Seconds until the code expires, and until a new one may be asked for.
  final codeSecondsLeft = 0.obs;
  final resendIn = 0.obs;
  Timer? _codeTimer;

  /// A new code may be asked for this long after the last one (M04: 60 s). The server also limits it to 10 an hour.
  static const resendDelay = Duration(seconds: 60);

  static final _sixDigits = RegExp(r'^\d{6}$');

  RxBool get busy => _auth.busy;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map) {
      final ended = args[LoginArgs.sessionEnded];
      if (ended is SessionEndReason) {
        sessionEnded.value = ended;
      }
      passwordWasReset.value = args[LoginArgs.passwordReset] == true;
    }
    // An account turned away while the app restored its session (a role change, for example).
    final turnedAway = _auth.accessIssue.value;
    if (turnedAway != null) {
      issue.value = _issueOf(turnedAway);
    }
  }

  @override
  void onReady() {
    super.onReady();
    final ended = sessionEnded.value;
    if (ended != null) {
      unawaited(_showSessionEnded(ended));
    }
  }

  Future<void> _showSessionEnded(SessionEndReason reason) async {
    await Get.bottomSheet<void>(
      SessionEndedSheet(reason: reason),
      isDismissible: false,
      enableDrag: false,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.rsheet),
        ),
      ),
    );
    sessionEnded.value = null;
    _auth.acknowledgeSessionEnd();
  }

  @override
  void onClose() {
    _codeTimer?.cancel();
    email.dispose();
    password.dispose();
    code.dispose();
    recoveryCode.dispose();
    super.onClose();
  }

  void togglePasswordVisibility() =>
      obscurePassword.value = !obscurePassword.value;

  /// Validates, then signs in. On success the app moves to home; super admins and company admins move to the code
  /// step first.
  Future<void> submit() async {
    if (busy.value) {
      return;
    }
    final value = email.text.trim();
    emailError.value = value.isEmpty
        ? FieldError.required
        : value.length > 254 || !_email.hasMatch(value)
        ? FieldError.invalidEmail
        : null;
    passwordError.value = password.text.isEmpty ? FieldError.required : null;
    if (emailError.value != null || passwordError.value != null) {
      return;
    }
    issue.value = null;
    reference.value = null;
    passwordWasReset.value = false;
    if (!await _connectivity.refreshNow()) {
      issue.value = LoginIssue.offline;
      return;
    }
    final step = await _signIn();
    switch (step) {
      case SignInStep.signedIn:
        await _enterApp();
      case SignInStep.verificationRequired:
        await _openSecondStep();
      case SignInStep.failed:
        _reportSignInFailure();
    }
  }

  /// Opens the page of the pending second step. With [replace] it takes the place of the current step's page (the
  /// e-mailed code is followed by the authenticator link).
  Future<void> _openSecondStep({bool replace = false}) async {
    code.clear();
    recoveryCode.clear();
    useRecoveryCode.value = false;
    attemptsLeft.value = null;
    unlockAt.value = null;
    codeIssue.value = null;
    final route = switch (method) {
      VerificationMethod.totpSetup => AppRoutes.totpSetup,
      _ => AppRoutes.verifyCode,
    };
    switch (method) {
      case VerificationMethod.email || null:
        _startCodeStep();
      case VerificationMethod.totpSetup:
        resendIn.value = 0;
        _startTimer();
      case VerificationMethod.totp:
        _codeTimer?.cancel();
        resendIn.value = 0;
        codeSecondsLeft.value = 0;
    }
    if (!replace) {
      await Get.toNamed<void>(route);
      return;
    }
    _switchingStep = true;
    try {
      unawaited(Get.offNamed<void>(route));
      // The old page's pop runs within this frame.
      await Future<void>.delayed(Duration.zero);
    } finally {
      _switchingStep = false;
    }
  }

  /// Switches the authenticator step between the app's code and a recovery code («فقدت هاتفي»).
  void toggleRecoveryCode() {
    useRecoveryCode.value = !useRecoveryCode.value;
    codeIssue.value = null;
    attemptsLeft.value = null;
  }

  /// True while the authenticator code is refused (429 `AUTH-029`).
  bool get totpLocked {
    final until = unlockAt.value;
    return until != null && until.isAfter(DateTime.now().toUtc());
  }

  /// M04: sends the asked code with the same e-mail and password: the e-mailed code, the authenticator's code (or a
  /// recovery code), or the first code of a new link.
  Future<void> submitCode() async {
    if (busy.value) {
      return;
    }
    final current = method;
    final usingRecovery =
        current == VerificationMethod.totp && useRecoveryCode.value;
    String? digits;
    String? recovery;
    if (usingRecovery) {
      recovery = recoveryCode.text.trim();
      if (recovery.isEmpty || recovery.length > 20) {
        codeIssue.value = CodeIssue.recoveryFormat;
        return;
      }
    } else {
      digits = code.text.trim();
      if (!_sixDigits.hasMatch(digits)) {
        codeIssue.value = CodeIssue.format;
        return;
      }
    }
    if (current == VerificationMethod.totp && totpLocked) {
      codeIssue.value = CodeIssue.totpLocked;
      return;
    }
    if (current != VerificationMethod.totp && codeSecondsLeft.value <= 0) {
      if (current == VerificationMethod.totpSetup) {
        _restartAfterExpiredSetup();
        return;
      }
      codeIssue.value = CodeIssue.expired;
      return;
    }
    codeIssue.value = null;
    if (!await _connectivity.refreshNow()) {
      codeIssue.value = CodeIssue.offline;
      return;
    }
    final step = await _signIn(
      verificationCode: digits,
      recoveryCode: recovery,
    );
    switch (step) {
      case SignInStep.signedIn:
        await _enterApp(viaRecoveryCode: usingRecovery);
      case SignInStep.verificationRequired:
        if (method != current) {
          // The e-mailed code of an admin without an app is followed by the link step.
          await _openSecondStep(replace: true);
        } else {
          // The server asked for a code again: for the e-mail, the old one is gone and a new one was sent.
          code.clear();
          if (current == VerificationMethod.email) {
            _startCodeStep();
          }
        }
      case SignInStep.failed:
        _reportCodeFailure();
    }
  }

  /// The authenticator link expired: back to the form, which starts over with a new e-mailed code.
  void _restartAfterExpiredSetup() {
    leaveCodeStep();
    issue.value = LoginIssue.setupExpired;
    Get.back<void>();
  }

  /// The link step's «ابدأ من جديد» after its 10 minutes.
  void restartSetup() => _restartAfterExpiredSetup();

  /// Asks for a new code: the same sign-in call without a code (the web does the same).
  Future<void> resendCode() async {
    if (busy.value || resendIn.value > 0) {
      return;
    }
    codeIssue.value = null;
    if (!await _connectivity.refreshNow()) {
      codeIssue.value = CodeIssue.offline;
      return;
    }
    final step = await _signIn();
    switch (step) {
      case SignInStep.verificationRequired:
        code.clear();
        _startCodeStep();
      case SignInStep.signedIn:
        await _enterApp();
      case SignInStep.failed:
        _reportCodeFailure();
    }
  }

  /// Back to the form (M04 «رجوع»): the pending code is dropped; the e-mail and password stay.
  void leaveCodeStep() {
    if (_switchingStep) {
      return;
    }
    _codeTimer?.cancel();
    code.clear();
    recoveryCode.clear();
    useRecoveryCode.value = false;
    attemptsLeft.value = null;
    unlockAt.value = null;
    codeIssue.value = null;
    _auth.cancelVerification();
  }

  Future<SignInStep> _signIn({String? verificationCode, String? recoveryCode}) {
    return _auth.signIn(
      identifier: email.text.trim(),
      password: password.text,
      rememberMe: rememberMe.value,
      verificationCode: verificationCode,
      recoveryCode: recoveryCode,
    );
  }

  /// Into the app. Recovery codes of a link made during this sign-in are shown first (once); after a sign-in with a
  /// recovery code the user is offered to link the new phone.
  Future<void> _enterApp({bool viaRecoveryCode = false}) async {
    _codeTimer?.cancel();
    password.clear();
    code.clear();
    recoveryCode.clear();
    final codes = _auth.takeRecoveryCodes();
    if (codes.isNotEmpty) {
      await Get.offAllNamed<void>(
        AppRoutes.recoveryCodes,
        arguments: RecoveryCodesArgs(codes: codes, next: AppRoutes.home),
      );
      return;
    }
    if (!viaRecoveryCode) {
      await Get.offAllNamed<void>(AppRoutes.home);
      return;
    }
    final linkNow =
        await Get.dialog<bool>(
          const RecoveryCodeUsedDialog(),
          barrierDismissible: false,
        ) ??
        false;
    final home = Get.offAllNamed<void>(AppRoutes.home);
    if (linkNow) {
      unawaited(Get.toNamed<void>(AppRoutes.security));
    }
    await home;
  }

  void _startCodeStep() {
    codeIssue.value = null;
    resendIn.value = resendDelay.inSeconds;
    _startTimer();
  }

  void _startTimer() {
    _codeTimer?.cancel();
    _codeTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (resendIn.value > 0) {
        resendIn.value--;
      }
      _tick();
    });
    _tick();
  }

  void _tick() {
    final now = DateTime.now().toUtc();
    final expiresAt = method == VerificationMethod.totp
        ? null
        : _auth.verificationExpiresAt.value;
    final left = expiresAt == null
        ? 0
        : (expiresAt.difference(now).inMilliseconds / 1000).ceil();
    codeSecondsLeft.value = left < 0 ? 0 : left;
    final until = unlockAt.value;
    if (until != null && !until.isAfter(now)) {
      unlockAt.value = null;
      if (codeIssue.value == CodeIssue.totpLocked) {
        codeIssue.value = null;
      }
    }
    if (codeSecondsLeft.value == 0 &&
        resendIn.value == 0 &&
        unlockAt.value == null) {
      _codeTimer?.cancel();
    }
  }

  void _reportSignInFailure() {
    final access = _auth.accessIssue.value;
    if (access != null) {
      issue.value = _issueOf(access);
      return;
    }
    final failure = _auth.failure.value;
    issue.value = issueFor(failure);
    reference.value = issue.value == LoginIssue.generic
        ? failure?.requestId
        : null;
  }

  /// A failure on the code step. A refused code stays on the step; anything about the account itself (wrong password,
  /// disabled, role) goes back to the form with its message.
  void _reportCodeFailure() {
    final failure = _auth.failure.value;
    attemptsLeft.value = null;
    if (failure?.code == 'AUTH-030' && _auth.accessIssue.value == null) {
      _restartAfterExpiredSetup();
      return;
    }
    if (failure?.code == 'AUTH-028') {
      attemptsLeft.value = failure?.attemptsLeft;
    }
    if (failure?.code == 'AUTH-029') {
      unlockAt.value =
          failure?.unlockAt ??
          DateTime.now().toUtc().add(const Duration(minutes: 15));
      code.clear();
      _startTimer();
    }
    final codeProblem = switch (failure?.code) {
      'AUTH-021' => CodeIssue.invalid,
      'AUTH-022' => CodeIssue.rateLimited,
      'AUTH-028' => CodeIssue.wrongTotp,
      'AUTH-029' => CodeIssue.totpLocked,
      'AUTH-033' => CodeIssue.totpUnreadable,
      'BR000' =>
        useRecoveryCode.value ? CodeIssue.recoveryFormat : CodeIssue.format,
      _ => switch (failure?.kind) {
        FailureKind.network || FailureKind.timeout => CodeIssue.offline,
        FailureKind.rateLimited => CodeIssue.rateLimited,
        _ => null,
      },
    };
    if (codeProblem != null && _auth.accessIssue.value == null) {
      codeIssue.value = codeProblem;
      return;
    }
    leaveCodeStep();
    _reportSignInFailure();
    Get.back<void>();
  }

  static LoginIssue _issueOf(MobileAccessIssue access) => switch (access) {
    MobileAccessIssue.roleNotAllowed => LoginIssue.roleNotAllowed,
    MobileAccessIssue.noCompany => LoginIssue.noCompany,
    MobileAccessIssue.activationRequired => LoginIssue.activationRequired,
  };

  /// Maps a sign-in failure to the screen's state (INTEGRATION_CONTRACT §3.4: 401 `AUTH-001`, 403 `U403`,
  /// 423 `U423`).
  static LoginIssue issueFor(AppFailure? failure) {
    if (failure == null) {
      return LoginIssue.generic;
    }
    return switch (failure.kind) {
      FailureKind.unauthorized ||
      FailureKind.validation => LoginIssue.invalidCredentials,
      FailureKind.forbidden when failure.code == 'U403' => LoginIssue.disabled,
      FailureKind.forbidden when failure.code == 'AUTH-023' =>
        LoginIssue.noEmail,
      FailureKind.locked => LoginIssue.locked,
      FailureKind.network || FailureKind.timeout => LoginIssue.offline,
      FailureKind.rateLimited => LoginIssue.rateLimited,
      FailureKind.maintenance => LoginIssue.maintenance,
      _ => LoginIssue.generic,
    };
  }
}
