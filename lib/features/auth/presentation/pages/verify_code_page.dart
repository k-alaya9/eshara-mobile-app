import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/code_boxes.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/entities/mfa.dart';
import '../controllers/login_controller.dart';
import '../widgets/totp_widgets.dart';

/// The message of a refused second-step code.
String codeIssueText(
  BuildContext context,
  CodeIssue issue, {
  int? attemptsLeft,
  DateTime? unlockAt,
  bool recovery = false,
}) {
  final l10n = AppLocalizations.of(context);
  return switch (issue) {
    CodeIssue.format => l10n.codeErrorFormat,
    CodeIssue.invalid => l10n.codeErrorInvalid,
    CodeIssue.expired => l10n.verifyExpired,
    CodeIssue.rateLimited => l10n.codeErrorRateLimited,
    CodeIssue.wrongTotp => [
      recovery ? l10n.codeErrorWrongRecovery : l10n.codeErrorWrongTotp,
      if (attemptsLeft != null) l10n.codeAttemptsLeft(attemptsLeft),
    ].join(' '),
    CodeIssue.totpLocked => l10n.codeErrorTotpLocked(
      unlockTimeOf(context, unlockAt),
    ),
    CodeIssue.recoveryFormat => l10n.codeErrorRecoveryFormat,
    CodeIssue.totpUnreadable => l10n.codeErrorTotpUnreadable,
    CodeIssue.offline => l10n.loginErrorOffline,
    CodeIssue.generic => l10n.loginErrorGeneric,
  };
}

/// M04, the second sign-in step, in two forms:
/// - `EMAIL`: a 6-digit code was e-mailed (valid `expiresIn`, 300 s), with «send a new code» after 60 s;
/// - `TOTP`: the authenticator app's code, or a recovery code («فقدت هاتفي»). No expiry and no e-mail.
///
/// The code is sent with the same sign-in call. It runs on the sign-in form's controller, which stays alive under
/// this page.
class VerifyCodePage extends GetView<LoginController> {
  const VerifyCodePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          controller.leaveCodeStep();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          leading: IconButton(
            tooltip: l10n.back,
            icon: const BackButtonIcon(),
            onPressed: Get.back<void>,
          ),
          title: Obx(
            () => Text(
              controller.method == VerificationMethod.totp
                  ? l10n.totpTitle
                  : l10n.verifyTitle,
            ),
          ),
        ),
        body: SafeArea(
          child: Obx(
            () => controller.method == VerificationMethod.totp
                ? _AppCodeStep(controller)
                : _EmailCodeStep(controller),
          ),
        ),
      ),
    );
  }
}

class _EmailCodeStep extends StatelessWidget {
  const _EmailCodeStep(this.controller);

  final LoginController controller;

  @override
  Widget build(BuildContext context) => Obx(() => _build(context));

  Widget _build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final busy = controller.busy.value;
    final issue = controller.codeIssue.value;
    final expired = controller.codeSecondsLeft.value == 0;
    final wait = controller.resendIn.value;
    return ListView(
      padding: const EdgeInsetsDirectional.all(AppSizes.pagePadding),
      children: [
        Text(
          l10n.verifyBody(controller.email.text.trim()),
          style: TextStyle(color: AppColors.textMuted, height: 1.6),
        ),
        const SizedBox(height: AppSpacing.s6),
        CodeBoxes(
          fieldKey: const Key('verify.code'),
          controller: controller.code,
          semanticLabel: l10n.verifyCodeLabel,
          enabled: !busy && !expired,
          error: issue == CodeIssue.invalid || issue == CodeIssue.format,
          onCompleted: () => unawaited(controller.submitCode()),
        ),
        const SizedBox(height: AppSpacing.s3),
        if (issue != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: AppSpacing.s3),
            child: InlineMessage(
              text: codeIssueText(context, issue),
              tone: issue == CodeIssue.offline
                  ? MessageTone.warning
                  : MessageTone.danger,
            ),
          )
        else if (expired)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: AppSpacing.s3),
            child: InlineMessage(
              text: l10n.verifyExpired,
              tone: MessageTone.warning,
            ),
          ),
        Row(
          children: [
            Expanded(
              child: Text(
                expired
                    ? ''
                    : l10n.verifyExpiresIn(
                        clockOf(controller.codeSecondsLeft.value),
                      ),
                style: TextStyle(color: AppColors.textMuted),
              ),
            ),
            TextButton(
              key: const Key('verify.resend'),
              onPressed: busy || wait > 0
                  ? null
                  : () => unawaited(controller.resendCode()),
              child: Text(
                wait > 0
                    ? l10n.forgotResendIn(clockOf(wait))
                    : l10n.verifyResend,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s8),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller.code,
          builder: (context, value, _) => PrimaryButton(
            key: const Key('verify.submit'),
            label: busy ? l10n.verifyVerifying : l10n.verifySubmit,
            loading: busy,
            onPressed: value.text.length == 6 && !expired
                ? () => unawaited(controller.submitCode())
                : null,
          ),
        ),
        const SizedBox(height: AppSpacing.s2),
        Center(
          child: TextButton(
            onPressed: busy ? null : Get.back<void>,
            child: Text(l10n.verifyBack),
          ),
        ),
      ],
    );
  }
}

/// `TOTP`: the app's current code, or a recovery code instead.
class _AppCodeStep extends StatelessWidget {
  const _AppCodeStep(this.controller);

  final LoginController controller;

  @override
  Widget build(BuildContext context) => Obx(() => _build(context));

  Widget _build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final busy = controller.busy.value;
    final issue = controller.codeIssue.value;
    final recovery = controller.useRecoveryCode.value;
    final locked = controller.totpLocked;
    final input = recovery ? controller.recoveryCode : controller.code;
    return ListView(
      padding: const EdgeInsetsDirectional.all(AppSizes.pagePadding),
      children: [
        Text(
          recovery ? l10n.recoveryCodeBody : l10n.totpBody,
          style: TextStyle(color: AppColors.textMuted, height: 1.6),
        ),
        const SizedBox(height: AppSpacing.s6),
        if (recovery)
          LabeledField(
            label: l10n.recoveryCodeLabel,
            child: TextField(
              key: const Key('verify.recovery'),
              controller: controller.recoveryCode,
              enabled: !busy && !locked,
              autocorrect: false,
              enableSuggestions: false,
              textCapitalization: TextCapitalization.characters,
              textDirection: TextDirection.ltr,
              textInputAction: TextInputAction.done,
              maxLength: 20,
              style: const TextStyle(fontFamily: AppFonts.mono),
              decoration: const InputDecoration(
                hintText: 'XXXXX-XXXXX',
                counterText: '',
              ),
              onSubmitted: (_) => unawaited(controller.submitCode()),
            ),
          )
        else
          CodeBoxes(
            fieldKey: const Key('verify.code'),
            controller: controller.code,
            semanticLabel: l10n.totpCodeLabel,
            enabled: !busy && !locked,
            error: issue == CodeIssue.wrongTotp || issue == CodeIssue.format,
            onCompleted: () => unawaited(controller.submitCode()),
          ),
        const SizedBox(height: AppSpacing.s3),
        if (issue != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: AppSpacing.s3),
            child: InlineMessage(
              key: const Key('verify.issue'),
              text: codeIssueText(
                context,
                issue,
                attemptsLeft: controller.attemptsLeft.value,
                unlockAt: controller.unlockAt.value,
                recovery: recovery,
              ),
              tone: issue == CodeIssue.offline || issue == CodeIssue.totpLocked
                  ? MessageTone.warning
                  : MessageTone.danger,
            ),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            key: const Key('verify.toggleRecovery'),
            onPressed: busy ? null : controller.toggleRecoveryCode,
            child: Text(recovery ? l10n.totpUseApp : l10n.totpLostPhone),
          ),
        ),
        const SizedBox(height: AppSpacing.s6),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: input,
          builder: (context, value, _) {
            final text = value.text.trim();
            final ready = recovery ? text.isNotEmpty : text.length == 6;
            return PrimaryButton(
              key: const Key('verify.submit'),
              label: busy ? l10n.verifyVerifying : l10n.verifySubmit,
              loading: busy,
              onPressed: ready && !locked
                  ? () => unawaited(controller.submitCode())
                  : null,
            );
          },
        ),
        const SizedBox(height: AppSpacing.s2),
        Center(
          child: TextButton(
            onPressed: busy ? null : Get.back<void>,
            child: Text(l10n.verifyBack),
          ),
        ),
      ],
    );
  }
}
