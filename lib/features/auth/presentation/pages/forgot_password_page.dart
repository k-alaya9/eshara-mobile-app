import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../controllers/forgot_password_controller.dart';

class ForgotPasswordBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(ForgotPasswordController.new);
}

/// M05: request a reset code by e-mail, then set a new password with it.
class ForgotPasswordPage extends GetView<ForgotPasswordController> {
  const ForgotPasswordPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        leading: IconButton(
          tooltip: l10n.back,
          icon: const BackButtonIcon(),
          onPressed: Get.back<void>,
        ),
        title: Obx(
          () => Text(
            controller.step.value == ForgotStep.request
                ? l10n.forgotTitle
                : l10n.forgotSentTitle,
          ),
        ),
      ),
      body: SafeArea(
        child: Obx(
          () => ListView(
            padding: const EdgeInsetsDirectional.all(AppSizes.pagePadding),
            children: [
              Text(
                controller.step.value == ForgotStep.request
                    ? l10n.forgotBody
                    : l10n.forgotSentBody,
                style: TextStyle(color: AppColors.textMuted, height: 1.6),
              ),
              const SizedBox(height: AppSpacing.s6),
              if (controller.issue.value case final issue?)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    bottom: AppSpacing.s4,
                  ),
                  child: InlineMessage(
                    text: switch (issue) {
                      ForgotIssue.offline => l10n.loginErrorOffline,
                      ForgotIssue.rateLimited => l10n.forgotRateLimited,
                      ForgotIssue.codeRejected => l10n.resetCodeWrong,
                      ForgotIssue.generic => l10n.loginErrorGeneric,
                    },
                    tone: issue == ForgotIssue.offline
                        ? MessageTone.warning
                        : MessageTone.danger,
                  ),
                ),
              if (controller.step.value == ForgotStep.request)
                ..._requestStep(l10n)
              else
                ..._resetStep(l10n),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _requestStep(AppLocalizations l10n) {
    return [
      LabeledField(
        label: l10n.emailLabel,
        child: TextField(
          key: const Key('forgot.email'),
          controller: controller.email,
          keyboardType: TextInputType.emailAddress,
          textDirection: TextDirection.ltr,
          autocorrect: false,
          enabled: !controller.busy.value,
          onSubmitted: (_) => controller.requestCode(),
          decoration: InputDecoration(
            errorText: controller.emailInvalid.value ? l10n.emailInvalid : null,
          ),
        ),
      ),
      const SizedBox(height: AppSpacing.s8),
      PrimaryButton(
        key: const Key('forgot.send'),
        label: controller.busy.value ? l10n.forgotSending : l10n.forgotSend,
        loading: controller.busy.value,
        onPressed: controller.requestCode,
      ),
    ];
  }

  List<Widget> _resetStep(AppLocalizations l10n) {
    final wait = controller.resendIn.value;
    final time = '${wait ~/ 60}:${(wait % 60).toString().padLeft(2, '0')}';
    return [
      LabeledField(
        label: l10n.resetCodeLabel,
        child: TextField(
          key: const Key('forgot.code'),
          controller: controller.code,
          keyboardType: TextInputType.number,
          textDirection: TextDirection.ltr,
          maxLength: 6,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          autofillHints: const [AutofillHints.oneTimeCode],
          enabled: !controller.busy.value,
          style: const TextStyle(
            fontFamily: AppFonts.mono,
            fontFamilyFallback: AppFonts.monoFallback,
            letterSpacing: 6,
            fontSize: AppTextSize.txl,
          ),
          decoration: InputDecoration(
            counterText: '',
            errorText: controller.codeInvalid.value
                ? l10n.resetCodeInvalid
                : null,
          ),
        ),
      ),
      const SizedBox(height: AppSpacing.s4),
      LabeledField(
        label: l10n.newPasswordLabel,
        child: TextField(
          key: const Key('forgot.password'),
          controller: controller.newPassword,
          obscureText: true,
          autofillHints: const [AutofillHints.newPassword],
          enabled: !controller.busy.value,
          decoration: InputDecoration(
            errorText: controller.passwordInvalid.value
                ? l10n.passwordLength
                : null,
          ),
        ),
      ),
      const SizedBox(height: AppSpacing.s4),
      LabeledField(
        label: l10n.confirmPasswordLabel,
        child: TextField(
          key: const Key('forgot.confirm'),
          controller: controller.confirmPassword,
          obscureText: true,
          enabled: !controller.busy.value,
          onSubmitted: (_) => controller.resetPassword(),
          decoration: InputDecoration(
            errorText: controller.passwordMismatch.value
                ? l10n.passwordMismatch
                : null,
          ),
        ),
      ),
      const SizedBox(height: AppSpacing.s6),
      PrimaryButton(
        key: const Key('forgot.reset'),
        label: l10n.resetSubmit,
        loading: controller.busy.value,
        onPressed: controller.resetPassword,
      ),
      const SizedBox(height: AppSpacing.s3),
      Center(
        child: TextButton(
          onPressed: wait > 0 || controller.busy.value
              ? null
              : controller.requestCode,
          child: Text(wait > 0 ? l10n.forgotResendIn(time) : l10n.forgotResend),
        ),
      ),
      Center(
        child: TextButton(
          onPressed: Get.back<void>,
          child: Text(l10n.forgotBackToLogin),
        ),
      ),
    ];
  }
}
