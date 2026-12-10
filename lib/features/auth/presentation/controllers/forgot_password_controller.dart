import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../../app/app_routes.dart';
import '../../../../core/connectivity/connectivity_service.dart';
import '../../../../core/errors/app_failure.dart';
import '../../domain/repositories/auth_repository.dart';

enum ForgotStep {
  /// Enter the e-mail address.
  request,

  /// The code was requested: enter it with the new password.
  reset,
}

enum ForgotIssue { offline, rateLimited, codeRejected, generic }

/// M05 against the backend's reset flow (INTEGRATION_CONTRACT §3.1): `POST /auth/password/forgot` always answers 202
/// and e-mails a 6-digit code (valid 15 min, one per minute); `POST /auth/password/reset` takes the code and the new
/// password (8-64 characters) and ends every session of the account. The design shows a link; the backend sends a
/// code, so the screen asks for it (docs/QUESTIONS.md).
class ForgotPasswordController extends GetxController {
  ForgotPasswordController({
    AuthRepository? repository,
    ConnectivityService? connectivity,
    this.resendDelay = const Duration(seconds: 60),
  }) : _injectedRepository = repository,
       _injectedConnectivity = connectivity;

  final AuthRepository? _injectedRepository;
  final ConnectivityService? _injectedConnectivity;

  /// How long before another code may be requested (the server allows one per minute).
  final Duration resendDelay;

  AuthRepository get _repository =>
      _injectedRepository ?? Get.find<AuthRepository>();
  ConnectivityService get _connectivity =>
      _injectedConnectivity ?? Get.find<ConnectivityService>();

  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _code = RegExp(r'^\d{6}$');

  final email = TextEditingController();
  final code = TextEditingController();
  final newPassword = TextEditingController();
  final confirmPassword = TextEditingController();

  final step = ForgotStep.request.obs;
  final busy = false.obs;
  final issue = Rxn<ForgotIssue>();
  final emailInvalid = false.obs;
  final codeInvalid = false.obs;
  final passwordInvalid = false.obs;
  final passwordMismatch = false.obs;

  /// Seconds before another code may be requested.
  final resendIn = 0.obs;
  Timer? _timer;

  @override
  void onInit() {
    super.onInit();
    final prefilled = Get.arguments;
    if (prefilled is String) {
      email.text = prefilled;
    }
  }

  @override
  void onClose() {
    _timer?.cancel();
    email.dispose();
    code.dispose();
    newPassword.dispose();
    confirmPassword.dispose();
    super.onClose();
  }

  Future<void> requestCode() async {
    if (busy.value || resendIn.value > 0) {
      return;
    }
    final value = email.text.trim();
    emailInvalid.value = value.length > 254 || !_email.hasMatch(value);
    if (emailInvalid.value) {
      return;
    }
    await _run(() async {
      await _repository.requestPasswordReset(value);
      step.value = ForgotStep.reset;
      _startResendTimer();
    });
  }

  Future<void> resetPassword() async {
    if (busy.value) {
      return;
    }
    codeInvalid.value = !_code.hasMatch(code.text.trim());
    final password = newPassword.text;
    passwordInvalid.value = password.length < 8 || password.length > 64;
    passwordMismatch.value =
        !passwordInvalid.value && password != confirmPassword.text;
    if (codeInvalid.value || passwordInvalid.value || passwordMismatch.value) {
      return;
    }
    await _run(() async {
      await _repository.resetPassword(
        loginValue: email.text.trim(),
        resetCode: code.text.trim(),
        newPassword: password,
      );
      await Get.offAllNamed<void>(
        AppRoutes.login,
        arguments: {LoginArgs.passwordReset: true},
      );
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    issue.value = null;
    if (!await _connectivity.refreshNow()) {
      issue.value = ForgotIssue.offline;
      return;
    }
    busy.value = true;
    try {
      await action();
    } on AppFailure catch (failure) {
      issue.value = switch (failure.kind) {
        FailureKind.network || FailureKind.timeout => ForgotIssue.offline,
        FailureKind.rateLimited => ForgotIssue.rateLimited,
        FailureKind.validation ||
        FailureKind.unauthorized ||
        FailureKind.conflict ||
        FailureKind.notFound when step.value == ForgotStep.reset =>
          ForgotIssue.codeRejected,
        _ => ForgotIssue.generic,
      };
    } finally {
      busy.value = false;
    }
  }

  void _startResendTimer() {
    _timer?.cancel();
    resendIn.value = resendDelay.inSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      resendIn.value = resendIn.value - 1;
      if (resendIn.value <= 0) {
        resendIn.value = 0;
        timer.cancel();
      }
    });
  }
}
