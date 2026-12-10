import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/code_boxes.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/entities/mfa.dart';

/// `m:ss`.
String clockOf(int seconds) =>
    '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

/// A lock's end in the phone's local time, `HH:mm`.
String unlockTimeOf(BuildContext context, DateTime? at) {
  if (at == null) {
    return '';
  }
  return MaterialLocalizations.of(context).formatTimeOfDay(
    TimeOfDay.fromDateTime(at.toLocal()),
    alwaysUse24HourFormat: true,
  );
}

/// The body of the link screen, at sign-in (`TOTP_SETUP`) and in the security settings: the QR code, «open in the
/// authenticator app» (a QR code cannot be scanned with the same phone), the key for typing by hand, the 10-minute
/// countdown and the first code.
///
/// The secret and the QR code are shown only; they are never logged or stored.
class TotpSetupView extends StatelessWidget {
  const TotpSetupView({
    super.key,
    required this.setup,
    required this.intro,
    required this.code,
    required this.secondsLeft,
    required this.busy,
    required this.onSubmit,
    required this.onRestart,
    this.error,
    this.errorIsInvalid = false,
  });

  final TotpSetup setup;
  final String intro;
  final TextEditingController code;
  final int secondsLeft;
  final bool busy;
  final String? error;

  /// The code boxes turn red.
  final bool errorIsInvalid;
  final VoidCallback onSubmit;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final expired = secondsLeft <= 0;
    final svg = setup.qrSvg;
    return ListView(
      padding: const EdgeInsetsDirectional.all(AppSizes.pagePadding),
      children: [
        Text(intro, style: TextStyle(color: AppColors.textMuted, height: 1.6)),
        const SizedBox(height: AppSpacing.s5),
        if (svg != null)
          Center(
            child: Semantics(
              label: l10n.totpQrLabel,
              image: true,
              child: Container(
                key: const Key('totp.qr'),
                padding: const EdgeInsetsDirectional.all(AppSpacing.s3),
                decoration: BoxDecoration(
                  // A QR code needs a light background in the dark theme too.
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppRadius.r2xl),
                  border: Border.all(color: AppColors.border),
                ),
                child: SvgPicture.string(svg, width: 200, height: 200),
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.s4),
        OutlinedButton.icon(
          key: const Key('totp.openApp'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(AppSizes.button),
          ),
          icon: const Icon(Icons.open_in_new),
          label: Text(l10n.totpOpenApp),
          onPressed: () => unawaited(_openApp(l10n)),
        ),
        const SizedBox(height: AppSpacing.s1),
        Text(
          l10n.totpOpenAppHint,
          style: TextStyle(
            color: AppColors.textMuted,
            fontSize: AppTextSize.tsm,
          ),
        ),
        const SizedBox(height: AppSpacing.s4),
        Text(
          l10n.totpManualKey,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: AppSpacing.s2),
        Container(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.s3,
            vertical: AppSpacing.s2,
          ),
          decoration: BoxDecoration(
            color: AppColors.surfaceSubtle,
            borderRadius: BorderRadius.circular(AppRadius.rlg),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: SelectableText(
                    setup.groupedSecret,
                    key: const Key('totp.secret'),
                    style: const TextStyle(
                      fontFamily: AppFonts.mono,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),
              IconButton(
                key: const Key('totp.copySecret'),
                tooltip: l10n.copyAction,
                icon: const Icon(Icons.copy),
                onPressed: () => unawaited(
                  copyToClipboard(setup.secret, l10n.copiedMessage),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s5),
        Text(
          l10n.totpSetupCodeLabel,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: AppSpacing.s2),
        CodeBoxes(
          fieldKey: const Key('totp.code'),
          controller: code,
          semanticLabel: l10n.totpCodeLabel,
          enabled: !busy && !expired,
          error: errorIsInvalid,
          onCompleted: onSubmit,
        ),
        const SizedBox(height: AppSpacing.s3),
        if (expired)
          InlineMessage(
            key: const Key('totp.expired'),
            text: l10n.totpSetupExpired,
            tone: MessageTone.warning,
          )
        else ...[
          if (error case final text?)
            Padding(
              padding: const EdgeInsetsDirectional.only(bottom: AppSpacing.s3),
              child: InlineMessage(key: const Key('totp.issue'), text: text),
            ),
          Text(
            l10n.totpSetupExpiresIn(clockOf(secondsLeft)),
            style: TextStyle(color: AppColors.textMuted),
          ),
        ],
        const SizedBox(height: AppSpacing.s6),
        if (expired)
          PrimaryButton(
            key: const Key('totp.restart'),
            label: l10n.totpRestart,
            onPressed: onRestart,
          )
        else
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: code,
            builder: (context, value, _) => PrimaryButton(
              key: const Key('totp.submit'),
              label: busy ? l10n.verifyVerifying : l10n.totpConfirm,
              loading: busy,
              onPressed: value.text.length == 6 ? onSubmit : null,
            ),
          ),
      ],
    );
  }

  Future<void> _openApp(AppLocalizations l10n) async {
    final uri = Uri.tryParse(setup.otpauthUri);
    var opened = false;
    if (uri != null) {
      try {
        opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } on PlatformException {
        opened = false;
      }
    }
    if (!opened) {
      Get.rawSnackbar(message: l10n.totpNoApp);
    }
  }
}

/// Copies [text] and confirms with a short message.
Future<void> copyToClipboard(String text, String confirmation) async {
  await Clipboard.setData(ClipboardData(text: text));
  Get.rawSnackbar(message: confirmation, duration: const Duration(seconds: 2));
}

/// After a sign-in with a recovery code: link the new phone now (true) or later.
class RecoveryCodeUsedDialog extends StatelessWidget {
  const RecoveryCodeUsedDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.recoveryUsedTitle),
      content: Text(l10n.recoveryUsedBody),
      actions: [
        TextButton(
          key: const Key('recoveryUsed.later'),
          onPressed: () => Get.back<bool>(result: false),
          child: Text(l10n.later),
        ),
        FilledButton(
          key: const Key('recoveryUsed.link'),
          onPressed: () => Get.back<bool>(result: true),
          child: Text(l10n.recoveryUsedLink),
        ),
      ],
    );
  }
}
