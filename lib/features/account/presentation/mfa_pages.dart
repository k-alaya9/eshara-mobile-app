import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/code_boxes.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/domain/entities/mfa.dart';
import '../../auth/presentation/widgets/totp_widgets.dart';
import 'mfa_controller.dart';

/// The message of a refused authenticator request.
String mfaProblemText(
  BuildContext context,
  MfaProblem problem, {
  bool recovery = false,
}) {
  final l10n = AppLocalizations.of(context);
  String withAttempts(String text) => problem.attemptsLeft == null
      ? text
      : '$text ${l10n.codeAttemptsLeft(problem.attemptsLeft!)}';
  return switch (problem.issue) {
    MfaIssue.passwordRequired => l10n.currentPasswordRequired,
    MfaIssue.passwordInvalid => withAttempts(l10n.currentPasswordInvalid),
    MfaIssue.passwordLocked => l10n.mfaPasswordLocked(
      unlockTimeOf(context, problem.unlockAt),
    ),
    MfaIssue.codeFormat => l10n.codeErrorFormat,
    MfaIssue.codeInvalid => withAttempts(
      recovery ? l10n.codeErrorWrongRecovery : l10n.codeErrorWrongTotp,
    ),
    MfaIssue.codeLocked => l10n.codeErrorTotpLocked(
      unlockTimeOf(context, problem.unlockAt),
    ),
    MfaIssue.recoveryFormat => l10n.codeErrorRecoveryFormat,
    MfaIssue.setupExpired => l10n.totpSetupExpired,
    MfaIssue.stateChanged => l10n.mfaStateChanged,
    MfaIssue.unreadable => l10n.codeErrorTotpUnreadable,
    MfaIssue.offline => l10n.actionNeedsConnection,
    MfaIssue.generic => l10n.loginErrorGeneric,
  };
}

/// The authenticator card of the security page (M26): state, and the actions the role allows.
class MfaSection extends StatelessWidget {
  const MfaSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = Get.find<MfaController>();
    return Obx(() {
      final status = controller.status.value;
      final view = controller.view.value;
      final Widget body;
      if (view == MfaView.loading && status == null) {
        body = const SkeletonBox(
          key: Key('mfa.loading'),
          height: 120,
          radius: AppRadius.r3xl,
        );
      } else if (view == MfaView.error || status == null) {
        body = _Box(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.mfaLoadError),
              const SizedBox(height: AppSpacing.s2),
              OutlinedButton(
                key: const Key('mfa.retry'),
                onPressed: () => unawaited(controller.load()),
                child: Text(l10n.retry),
              ),
            ],
          ),
        );
      } else {
        body = _StatusCard(controller: controller, status: status);
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: AppSpacing.s1,
              bottom: AppSpacing.s2,
            ),
            child: Text(
              l10n.mfaTitle,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          body,
        ],
      );
    });
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.controller, required this.status});

  final MfaController controller;
  final MfaStatus status;

  @override
  Widget build(BuildContext context) => Obx(() => _build(context));

  Widget _build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final on = status.totpEnabled;
    final busy = controller.busy.value;
    final notice = controller.notice.value;
    final since = status.enabledAt;
    final muted = TextStyle(color: AppColors.textMuted, height: 1.5);
    return _Box(
      key: const Key('mfa.card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                on ? Icons.verified_user : Icons.shield_outlined,
                color: on ? FeedbackColors.success.solid : AppColors.textMuted,
              ),
              const SizedBox(width: AppSpacing.s2),
              Expanded(
                child: Text(
                  on ? l10n.mfaOn : l10n.mfaOff,
                  key: const Key('mfa.state'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s2),
          if (on) ...[
            if (since != null)
              Text(
                l10n.mfaEnabledSince(
                  MaterialLocalizations.of(context)
                      .formatMediumDate(since.toLocal()),
                ),
                style: muted,
              ),
            Text(
              l10n.mfaCodesLeft(status.recoveryCodesLeft),
              key: const Key('mfa.codesLeft'),
              style: muted,
            ),
          ] else
            Text(l10n.mfaOffBody, style: muted),
          if (status.required) Text(l10n.mfaRequiredNote, style: muted),
          if (!on && status.setupPending)
            Text(l10n.mfaSetupPending, style: muted),
          if (status.recoveryCodesLow) ...[
            const SizedBox(height: AppSpacing.s3),
            InlineMessage(
              key: const Key('mfa.codesLow'),
              text: l10n.mfaCodesLow,
              tone: MessageTone.warning,
            ),
          ],
          if (notice != null) ...[
            const SizedBox(height: AppSpacing.s3),
            InlineMessage(
              key: const Key('mfa.notice'),
              text: switch (notice) {
                MfaNotice.enabled => l10n.mfaEnabledDone,
                MfaNotice.disabled => l10n.mfaDisabledDone,
                MfaNotice.codesRenewed => l10n.mfaCodesDone,
                MfaNotice.stateChanged => l10n.mfaStateChanged,
              },
              tone: notice == MfaNotice.stateChanged
                  ? MessageTone.info
                  : MessageTone.success,
            ),
          ],
          const SizedBox(height: AppSpacing.s4),
          if (!on)
            PrimaryButton(
              key: const Key('mfa.enable'),
              label: l10n.mfaEnable,
              onPressed: busy
                  ? null
                  : () => unawaited(_run(context, MfaAction.enable)),
            )
          else ...[
            OutlinedButton.icon(
              key: const Key('mfa.changePhone'),
              icon: const Icon(Icons.phonelink_setup),
              label: Text(l10n.mfaChangePhone),
              onPressed: busy
                  ? null
                  : () => unawaited(_run(context, MfaAction.changePhone)),
            ),
            const SizedBox(height: AppSpacing.s2),
            OutlinedButton.icon(
              key: const Key('mfa.newCodes'),
              icon: const Icon(Icons.password),
              label: Text(l10n.mfaNewCodes),
              onPressed: busy
                  ? null
                  : () => unawaited(_run(context, MfaAction.newCodes)),
            ),
            if (!status.required) ...[
              const SizedBox(height: AppSpacing.s2),
              OutlinedButton.icon(
                key: const Key('mfa.disable'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: FeedbackColors.danger.ink,
                  side: BorderSide(color: FeedbackColors.danger.solid),
                ),
                icon: const Icon(Icons.no_encryption_outlined),
                label: Text(l10n.mfaDisable),
                onPressed: busy
                    ? null
                    : () => unawaited(_run(context, MfaAction.disable)),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Future<void> _run(BuildContext context, MfaAction action) async {
    final done = await Get.bottomSheet<bool>(
      _AuthorizeSheet(controller: controller, action: action),
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.rsheet),
        ),
      ),
    );
    if (done == true) {
      await controller.continueAfter(action);
    }
  }
}

/// Asks what [action] needs (password, the app's code or a recovery code) and sends it. Closes with true once the
/// server accepted it. What is typed lives only in this sheet.
class _AuthorizeSheet extends StatefulWidget {
  const _AuthorizeSheet({required this.controller, required this.action});

  final MfaController controller;
  final MfaAction action;

  @override
  State<_AuthorizeSheet> createState() => _AuthorizeSheetState();
}

class _AuthorizeSheetState extends State<_AuthorizeSheet> {
  final _password = TextEditingController();
  final _code = TextEditingController();
  final _recovery = TextEditingController();
  bool _useRecovery = false;
  MfaProblem? _problem;

  @override
  void dispose() {
    _password.dispose();
    _code.dispose();
    _recovery.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final action = widget.action;
    final factor = !action.needsFactor
        ? null
        : _useRecovery
        ? SecondFactor.recovery(_recovery.text)
        : SecondFactor.totp(_code.text);
    final problem = await widget.controller.authorize(
      action,
      password: _password.text,
      factor: factor,
    );
    if (!mounted) {
      return;
    }
    if (problem == null) {
      Get.back<bool>(result: true);
      return;
    }
    if (problem.issue == MfaIssue.stateChanged) {
      Get.back<bool>(result: false);
      return;
    }
    setState(() {
      _problem = problem;
      if (problem.issue == MfaIssue.codeInvalid ||
          problem.issue == MfaIssue.codeLocked) {
        _code.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final action = widget.action;
    final (title, body) = switch (action) {
      MfaAction.enable => (l10n.mfaEnable, l10n.mfaEnableBody),
      MfaAction.changePhone => (l10n.mfaChangePhone, l10n.mfaChangePhoneBody),
      MfaAction.newCodes => (l10n.mfaNewCodes, l10n.mfaNewCodesBody),
      MfaAction.disable => (l10n.mfaDisable, l10n.mfaDisableBody),
    };
    final problem = _problem;
    final passwordProblem =
        problem != null &&
        {
          MfaIssue.passwordRequired,
          MfaIssue.passwordInvalid,
          MfaIssue.passwordLocked,
        }.contains(problem.issue);
    return Padding(
      padding: EdgeInsetsDirectional.only(
        start: AppSizes.pagePadding,
        end: AppSizes.pagePadding,
        top: AppSpacing.s5,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.s5,
      ),
      child: Obx(() {
        final busy = widget.controller.busy.value;
        return SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: AppTextSize.tlg,
                ),
              ),
              const SizedBox(height: AppSpacing.s2),
              Text(body, style: TextStyle(color: AppColors.textMuted)),
              const SizedBox(height: AppSpacing.s4),
              if (action.needsPassword) ...[
                LabeledField(
                  label: l10n.currentPasswordLabel,
                  child: TextField(
                    key: const Key('mfa.password'),
                    controller: _password,
                    obscureText: true,
                    enabled: !busy,
                    autofillHints: const [AutofillHints.password],
                    decoration: InputDecoration(
                      errorText: passwordProblem
                          ? mfaProblemText(context, problem)
                          : null,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.s4),
              ],
              if (action.needsFactor) ...[
                if (_useRecovery)
                  LabeledField(
                    label: l10n.recoveryCodeLabel,
                    child: TextField(
                      key: const Key('mfa.recovery'),
                      controller: _recovery,
                      enabled: !busy,
                      autocorrect: false,
                      enableSuggestions: false,
                      textCapitalization: TextCapitalization.characters,
                      textDirection: TextDirection.ltr,
                      maxLength: 20,
                      style: const TextStyle(fontFamily: AppFonts.mono),
                      decoration: const InputDecoration(
                        hintText: 'XXXXX-XXXXX',
                        counterText: '',
                      ),
                    ),
                  )
                else ...[
                  Text(
                    l10n.totpCodeLabel,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: AppSpacing.s2),
                  CodeBoxes(
                    fieldKey: const Key('mfa.code'),
                    controller: _code,
                    semanticLabel: l10n.totpCodeLabel,
                    enabled: !busy,
                    error:
                        problem?.issue == MfaIssue.codeInvalid ||
                        problem?.issue == MfaIssue.codeFormat,
                  ),
                ],
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    key: const Key('mfa.toggleRecovery'),
                    onPressed: busy
                        ? null
                        : () => setState(() {
                            _useRecovery = !_useRecovery;
                            _problem = null;
                          }),
                    child: Text(
                      _useRecovery ? l10n.totpUseApp : l10n.totpLostPhone,
                    ),
                  ),
                ),
              ],
              if (problem != null && !passwordProblem) ...[
                const SizedBox(height: AppSpacing.s2),
                InlineMessage(
                  key: const Key('mfa.issue'),
                  text: mfaProblemText(
                    context,
                    problem,
                    recovery: _useRecovery,
                  ),
                  tone: problem.issue == MfaIssue.offline
                      ? MessageTone.warning
                      : MessageTone.danger,
                ),
              ],
              const SizedBox(height: AppSpacing.s4),
              PrimaryButton(
                key: const Key('mfa.submit'),
                label: l10n.mfaContinue,
                loading: busy,
                onPressed: busy ? null : () => unawaited(_submit()),
              ),
              const SizedBox(height: AppSpacing.s1),
              TextButton(
                onPressed: busy ? null : () => Get.back<bool>(result: false),
                child: Text(l10n.cancel),
              ),
            ],
          ),
        );
      }),
    );
  }
}

/// Linking an authenticator app (or a new phone) from the security settings. On success the recovery codes replace
/// this page.
class MfaSetupPage extends GetView<MfaController> {
  const MfaSetupPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && controller.setup.value != null) {
          controller.leaveSetup();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(title: Text(l10n.totpSetupTitle)),
        body: SafeArea(
          child: Obx(() {
            final setup = controller.setup.value;
            if (setup == null) {
              return const SizedBox.shrink();
            }
            final problem = controller.setupProblem.value;
            return TotpSetupView(
              setup: setup,
              intro: l10n.totpSetupBody,
              code: controller.code,
              secondsLeft: controller.setupSecondsLeft.value,
              busy: controller.busy.value,
              error: problem == null ? null : mfaProblemText(context, problem),
              errorIsInvalid:
                  problem?.issue == MfaIssue.codeInvalid ||
                  problem?.issue == MfaIssue.codeFormat,
              onSubmit: () => unawaited(controller.confirmSetup()),
              onRestart: Get.back<void>,
            );
          }),
        ),
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.r3xl),
        side: BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
        child: child,
      ),
    );
  }
}
