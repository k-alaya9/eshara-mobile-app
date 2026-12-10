import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/app_routes.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../controllers/login_controller.dart';

class LoginBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(LoginController.new);
}

/// M03: sign in with e-mail and password, remember me, language switch and the monitoring number. When the session
/// ended on the server, the S14 sheet opens over the form once.
class LoginPage extends GetView<LoginController> {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // The brand header (name and promise) over a white sheet with the form, as on the home.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.brand,
        body: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          AppSizes.pagePadding,
                          AppSpacing.s3,
                          AppSizes.pagePadding,
                          AppSpacing.s8,
                        ),
                        child: Column(
                          children: [
                            const Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: LanguageToggleButton(onBrand: true),
                            ),
                            const SizedBox(height: AppSpacing.s2),
                            const BrandLogo(size: 72),
                            const SizedBox(height: AppSpacing.s3),
                            Text(
                              l10n.appName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 30,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.s1),
                            Text(
                              l10n.loginSubtitle,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: .8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          AppSizes.pagePadding,
                          AppSpacing.s6,
                          AppSizes.pagePadding,
                          AppSpacing.s4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(28),
                          ),
                        ),
                        child: SafeArea(
                          top: false,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                l10n.loginTitle,
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall,
                              ),
                              const SizedBox(height: AppSpacing.s5),
                              _Notice(controller: controller),
                              _Form(controller: controller),
                              const Spacer(),
                              const SizedBox(height: AppSpacing.s6),
                              const _MonitoringFooter(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The message above the form: the failure of the last attempt, or the confirmation of a password reset.
class _Notice extends StatelessWidget {
  const _Notice({required this.controller});

  final LoginController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Obx(() {
      final issue = controller.issue.value;
      final Widget? message = issue != null
          ? InlineMessage(
              text: switch (issue) {
                LoginIssue.invalidCredentials => l10n.loginErrorInvalid,
                LoginIssue.disabled => l10n.loginErrorDisabled,
                LoginIssue.locked => l10n.loginErrorLocked,
                LoginIssue.offline => l10n.loginErrorOffline,
                LoginIssue.roleNotAllowed => l10n.loginErrorRoleNotAllowed,
                LoginIssue.noCompany => l10n.loginErrorNoCompany,
                LoginIssue.activationRequired => l10n.loginErrorActivation,
                LoginIssue.rateLimited => l10n.loginErrorRateLimited,
                LoginIssue.maintenance => l10n.loginErrorMaintenance,
                LoginIssue.noEmail => l10n.loginErrorNoEmail,
                LoginIssue.setupExpired => l10n.totpSetupExpired,
                LoginIssue.generic => l10n.loginErrorGeneric,
              },
              tone:
                  issue == LoginIssue.offline ||
                      issue == LoginIssue.setupExpired ||
                      issue == LoginIssue.roleNotAllowed ||
                      issue == LoginIssue.maintenance
                  ? MessageTone.warning
                  : MessageTone.danger,
              reference: controller.reference.value,
            )
          : controller.passwordWasReset.value
          ? InlineMessage(text: l10n.resetDone, tone: MessageTone.success)
          : null;
      if (message == null) {
        return const SizedBox.shrink();
      }
      return Padding(
        padding: const EdgeInsetsDirectional.only(bottom: AppSpacing.s4),
        child: message,
      );
    });
  }
}

class _Form extends StatelessWidget {
  const _Form({required this.controller});

  final LoginController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String? message(FieldError? error) => switch (error) {
      FieldError.required => null,
      FieldError.invalidEmail => l10n.emailInvalid,
      null => null,
    };
    return AutofillGroup(
      child: Obx(
        () => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LabeledField(
              label: l10n.emailLabel,
              child: TextField(
                key: const Key('login.email'),
                controller: controller.email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                autocorrect: false,
                textDirection: TextDirection.ltr,
                enabled: !controller.busy.value,
                decoration: InputDecoration(
                  errorText: controller.emailError.value == FieldError.required
                      ? l10n.emailRequired
                      : message(controller.emailError.value),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s4),
            LabeledField(
              label: l10n.passwordLabel,
              child: TextField(
                key: const Key('login.password'),
                controller: controller.password,
                obscureText: controller.obscurePassword.value,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                enabled: !controller.busy.value,
                onSubmitted: (_) => controller.submit(),
                decoration: InputDecoration(
                  errorText: controller.passwordError.value == null
                      ? null
                      : l10n.passwordRequired,
                  suffixIcon: IconButton(
                    tooltip: controller.obscurePassword.value
                        ? l10n.showPassword
                        : l10n.hidePassword,
                    onPressed: controller.togglePasswordVisibility,
                    icon: Icon(
                      controller.obscurePassword.value
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s3),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => controller.rememberMe.value =
                        !controller.rememberMe.value,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppSizes.touchTarget,
                      ),
                      child: Row(
                        children: [
                          Checkbox(
                            value: controller.rememberMe.value,
                            onChanged: (value) =>
                                controller.rememberMe.value = value ?? true,
                          ),
                          Flexible(child: Text(l10n.rememberMe)),
                        ],
                      ),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Get.toNamed<void>(
                    AppRoutes.forgotPassword,
                    arguments: controller.email.text.trim(),
                  ),
                  child: Text(l10n.forgotPasswordLink),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s4),
            PrimaryButton(
              key: const Key('login.submit'),
              label: l10n.signInButton,
              loading: controller.busy.value,
              onPressed: controller.submit,
            ),
          ],
        ),
      ),
    );
  }
}

/// «مركز المراقبة 24/7» and its number, which calls the centre.
class _MonitoringFooter extends StatelessWidget {
  const _MonitoringFooter();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    const phone = AppConfig.monitoringPhone;
    return Column(
      children: [
        Text(
          l10n.monitoringCenter,
          style: TextStyle(color: AppColors.textMuted),
        ),
        if (phone.isNotEmpty)
          TextButton(
            onPressed: () => unawaited(callMonitoringCentre()),
            child: const Text(
              phone,
              textDirection: TextDirection.ltr,
              style: TextStyle(
                fontFamily: AppFonts.mono,
                fontFamilyFallback: AppFonts.monoFallback,
                fontSize: AppTextSize.txl,
                letterSpacing: 1,
              ),
            ),
          ),
      ],
    );
  }
}

/// Opens the phone dialler on the monitoring centre's number. Returns false when there is no number or no dialler.
Future<bool> callMonitoringCentre() async {
  final digits = AppConfig.monitoringPhone.replaceAll(RegExp(r'[^0-9+]'), '');
  if (digits.isEmpty) {
    return false;
  }
  try {
    return await launchUrl(Uri(scheme: 'tel', path: digits));
  } on Object {
    return false;
  }
}
