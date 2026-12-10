import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../app/app_routes.dart';
import '../../../core/connectivity/connectivity_service.dart';
import '../../../core/errors/app_failure.dart';
import '../../auth/domain/entities/mfa.dart';
import '../../auth/domain/repositories/mfa_repository.dart';
import '../../auth/presentation/pages/recovery_codes_page.dart';

enum MfaView { loading, data, error }

/// What the user does with the authenticator app in the security settings.
enum MfaAction {
  /// Password only: no app yet.
  enable,

  /// Password and the current app's code (or a recovery code); the old app works until the new one is confirmed.
  changePhone,

  /// The current app's code (or a recovery code).
  newCodes,

  /// Password and the app's code (or a recovery code). Not for roles that need the app.
  disable;

  bool get needsPassword => this != newCodes;
  bool get needsFactor => this != enable;
}

/// Why an authenticator request was refused, for the screens.
enum MfaIssue {
  passwordRequired,

  /// 422 `AUTH-024`.
  passwordInvalid,

  /// 423 `AUTH-025`.
  passwordLocked,

  /// Not six digits (caught before sending, or `BR000`).
  codeFormat,

  /// 400 `AUTH-028`.
  codeInvalid,

  /// 429 `AUTH-029`.
  codeLocked,

  /// Empty or over 20 characters.
  recoveryFormat,

  /// 400 `AUTH-030`, or the 10 minutes passed on the device.
  setupExpired,

  /// 409 `AUTH-031` / 403 `AUTH-032`: the page was out of date; it is reloaded.
  stateChanged,

  /// 500 `AUTH-033`.
  unreadable,
  offline,
  generic,
}

/// A refused request, with the server's `attemptsLeft` / `unlockAt` when it sent them.
class MfaProblem {
  const MfaProblem(this.issue, {this.attemptsLeft, this.unlockAt});

  final MfaIssue issue;
  final int? attemptsLeft;
  final DateTime? unlockAt;
}

/// A confirmation shown on the security page after a change.
enum MfaNotice { enabled, disabled, codesRenewed, stateChanged }

/// The authenticator part of the security settings (any role): its state, turning it on, a new phone, new
/// recovery codes and turning it off. Passwords and codes are only passed through, never kept.
class MfaController extends GetxController {
  MfaController({MfaRepository? repository, ConnectivityService? connectivity})
    : _injectedRepository = repository,
      _injectedConnectivity = connectivity;

  final MfaRepository? _injectedRepository;
  final ConnectivityService? _injectedConnectivity;

  MfaRepository get _repository =>
      _injectedRepository ?? Get.find<MfaRepository>();
  ConnectivityService get _connectivity =>
      _injectedConnectivity ?? Get.find<ConnectivityService>();

  static final _sixDigits = RegExp(r'^\d{6}$');

  final view = MfaView.loading.obs;
  final status = Rxn<MfaStatus>();
  final notice = Rxn<MfaNotice>();

  /// True while an authorize or confirm request is in flight.
  final busy = false.obs;

  /// The link being confirmed on the setup page.
  final setup = Rxn<TotpSetup>();
  final code = TextEditingController();
  final setupProblem = Rxn<MfaProblem>();
  final setupSecondsLeft = 0.obs;
  Timer? _setupTimer;

  /// The codes of the last [MfaAction.newCodes], until shown.
  List<String> _codes = const [];

  @override
  void onInit() {
    super.onInit();
    unawaited(load());
  }

  @override
  void onClose() {
    _setupTimer?.cancel();
    code.dispose();
    super.onClose();
  }

  Future<void> load() async {
    view.value = MfaView.loading;
    try {
      status.value = await _repository.status();
      view.value = MfaView.data;
    } on AppFailure {
      view.value = MfaView.error;
    }
  }

  /// Validates and sends the first request of [action]. Null when it went through; the caller then closes its sheet
  /// and calls [continueAfter]. [MfaIssue.stateChanged] means the page was reloaded and the sheet should close.
  Future<MfaProblem?> authorize(
    MfaAction action, {
    String password = '',
    SecondFactor? factor,
  }) async {
    if (busy.value) {
      return null;
    }
    if (action.needsPassword && password.isEmpty) {
      return const MfaProblem(MfaIssue.passwordRequired);
    }
    if (action.needsFactor) {
      final problem = _checkFactor(factor);
      if (problem != null) {
        return problem;
      }
    }
    if (!await _connectivity.refreshNow()) {
      return const MfaProblem(MfaIssue.offline);
    }
    busy.value = true;
    notice.value = null;
    try {
      switch (action) {
        case MfaAction.enable || MfaAction.changePhone:
          _beginSetup(
            await _repository.startSetup(
              password: password,
              factor: action.needsFactor ? factor : null,
            ),
          );
        case MfaAction.newCodes:
          _codes = await _repository.regenerateRecoveryCodes(factor!);
        case MfaAction.disable:
          await _repository.disable(password: password, factor: factor!);
      }
      return null;
    } on AppFailure catch (failure) {
      final problem = problemOf(failure);
      if (problem.issue == MfaIssue.stateChanged) {
        notice.value = MfaNotice.stateChanged;
        unawaited(load());
      }
      return problem;
    } finally {
      busy.value = false;
    }
  }

  /// After [authorize] went through and its sheet closed: the setup page, the new codes, or the reloaded state.
  Future<void> continueAfter(MfaAction action) async {
    switch (action) {
      case MfaAction.enable || MfaAction.changePhone:
        await Get.toNamed<void>(AppRoutes.mfaSetup);
      case MfaAction.newCodes:
        final codes = _codes;
        _codes = const [];
        await Get.toNamed<void>(
          AppRoutes.recoveryCodes,
          arguments: RecoveryCodesArgs(codes: codes),
        );
        notice.value = MfaNotice.codesRenewed;
        await load();
      case MfaAction.disable:
        notice.value = MfaNotice.disabled;
        await load();
    }
  }

  /// The setup page: the new app's first code. On success the recovery codes replace the page.
  Future<void> confirmSetup() async {
    if (busy.value) {
      return;
    }
    final digits = code.text.trim();
    if (!_sixDigits.hasMatch(digits)) {
      setupProblem.value = const MfaProblem(MfaIssue.codeFormat);
      return;
    }
    if (setupSecondsLeft.value <= 0) {
      setupProblem.value = const MfaProblem(MfaIssue.setupExpired);
      return;
    }
    if (!await _connectivity.refreshNow()) {
      setupProblem.value = const MfaProblem(MfaIssue.offline);
      return;
    }
    busy.value = true;
    setupProblem.value = null;
    try {
      final codes = await _repository.confirmSetup(digits);
      _endSetup();
      notice.value = MfaNotice.enabled;
      unawaited(load());
      await Get.offNamed<void>(
        AppRoutes.recoveryCodes,
        arguments: RecoveryCodesArgs(codes: codes),
      );
    } on AppFailure catch (failure) {
      final problem = problemOf(failure);
      if (problem.issue == MfaIssue.setupExpired) {
        _setupTimer?.cancel();
        setupSecondsLeft.value = 0;
      }
      setupProblem.value = problem;
      code.clear();
    } finally {
      busy.value = false;
    }
  }

  /// Leaving the setup page unconfirmed: the server drops the link after 10 minutes; the old app stays on.
  void leaveSetup() {
    _endSetup();
    unawaited(load());
  }

  void _beginSetup(TotpSetup value) {
    setup.value = value;
    code.clear();
    setupProblem.value = null;
    _setupTimer?.cancel();
    _tick();
    _setupTimer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _endSetup() {
    _setupTimer?.cancel();
    setup.value = null;
    code.clear();
    setupProblem.value = null;
    setupSecondsLeft.value = 0;
  }

  void _tick() {
    final expiresAt = setup.value?.expiresAt;
    final left = expiresAt == null
        ? 0
        : (expiresAt.difference(DateTime.now().toUtc()).inMilliseconds / 1000)
              .ceil();
    setupSecondsLeft.value = left < 0 ? 0 : left;
    if (setupSecondsLeft.value == 0) {
      _setupTimer?.cancel();
    }
  }

  static MfaProblem? _checkFactor(SecondFactor? factor) {
    final totp = factor?.totpCode?.trim();
    final recovery = factor?.recoveryCode?.trim();
    if (recovery != null) {
      return recovery.isEmpty || recovery.length > 20
          ? const MfaProblem(MfaIssue.recoveryFormat)
          : null;
    }
    return totp != null && _sixDigits.hasMatch(totp)
        ? null
        : const MfaProblem(MfaIssue.codeFormat);
  }

  /// Maps a failure of the `/auth/mfa…` calls (INTEGRATION_CONTRACT §3.9 errors).
  static MfaProblem problemOf(AppFailure failure) {
    MfaProblem with_(MfaIssue issue) => MfaProblem(
      issue,
      attemptsLeft: failure.attemptsLeft,
      unlockAt: failure.unlockAt,
    );
    return switch (failure.code) {
      'AUTH-024' => with_(MfaIssue.passwordInvalid),
      'AUTH-025' => with_(MfaIssue.passwordLocked),
      'AUTH-028' => with_(MfaIssue.codeInvalid),
      'AUTH-029' => with_(MfaIssue.codeLocked),
      'AUTH-030' => const MfaProblem(MfaIssue.setupExpired),
      'AUTH-031' || 'AUTH-032' => const MfaProblem(MfaIssue.stateChanged),
      'AUTH-033' => const MfaProblem(MfaIssue.unreadable),
      'BR000' => const MfaProblem(MfaIssue.codeFormat),
      _ => switch (failure.kind) {
        FailureKind.network ||
        FailureKind.timeout => const MfaProblem(MfaIssue.offline),
        _ => const MfaProblem(MfaIssue.generic),
      },
    };
  }
}
