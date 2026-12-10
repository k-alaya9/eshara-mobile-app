import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../controllers/login_controller.dart';
import '../widgets/totp_widgets.dart';
import 'verify_code_page.dart';

/// Sign-in `TOTP_SETUP`: a super admin or company admin without an authenticator app links one before entering. The
/// app's first code is sent with the same sign-in call; the answer carries the tokens and the recovery codes.
///
/// It runs on the sign-in form's controller, which stays alive under this page.
class TotpSetupPage extends GetView<LoginController> {
  const TotpSetupPage({super.key});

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
          title: Text(l10n.totpSetupTitle),
        ),
        body: SafeArea(
          child: Obx(() {
            final setup = controller.setup;
            if (setup == null) {
              return const SizedBox.shrink();
            }
            final issue = controller.codeIssue.value;
            return TotpSetupView(
              setup: setup,
              intro: l10n.totpSetupRequiredBody,
              code: controller.code,
              secondsLeft: controller.codeSecondsLeft.value,
              busy: controller.busy.value,
              error: issue == null
                  ? null
                  : codeIssueText(
                      context,
                      issue,
                      attemptsLeft: controller.attemptsLeft.value,
                      unlockAt: controller.unlockAt.value,
                    ),
              errorIsInvalid:
                  issue == CodeIssue.wrongTotp || issue == CodeIssue.format,
              onSubmit: () => unawaited(controller.submitCode()),
              onRestart: controller.restartSetup,
            );
          }),
        ),
      ),
    );
  }
}
