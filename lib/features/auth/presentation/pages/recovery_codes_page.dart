import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../widgets/totp_widgets.dart';

/// Arguments of the recovery codes page.
class RecoveryCodesArgs {
  const RecoveryCodesArgs({required this.codes, this.next});

  final List<String> codes;

  /// Where «متابعة» goes, replacing every page (home, after a sign-in). Null: back to the page below, with `true`.
  final String? next;
}

/// The ten recovery codes, after a link at sign-in or in the settings, and after new codes. The server never sends
/// them again, so the page cannot be left until the user says they are saved. They are not stored or logged.
class RecoveryCodesPage extends StatefulWidget {
  const RecoveryCodesPage({super.key});

  @override
  State<RecoveryCodesPage> createState() => _RecoveryCodesPageState();
}

class _RecoveryCodesPageState extends State<RecoveryCodesPage> {
  late final RecoveryCodesArgs _args;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    _args = args is RecoveryCodesArgs
        ? args
        : const RecoveryCodesArgs(codes: []);
  }

  String _asText(AppLocalizations l10n) =>
      '${l10n.recoveryCodesFileTitle}\n\n${_args.codes.join('\n')}\n';

  Future<void> _saveFile(AppLocalizations l10n) async {
    const name = 'eshara-recovery-codes.txt';
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            utf8.encode(_asText(l10n)),
            mimeType: 'text/plain',
            name: name,
          ),
        ],
        fileNameOverrides: const [name],
      ),
    );
  }

  void _continue() {
    final next = _args.next;
    if (next != null) {
      unawaited(Get.offAllNamed<void>(next));
    } else {
      Get.back<bool>(result: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final codes = _args.codes;
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text(l10n.recoveryCodesTitle),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsetsDirectional.all(AppSizes.pagePadding),
            children: [
              InlineMessage(
                text: l10n.recoveryCodesWarning,
                tone: MessageTone.warning,
              ),
              const SizedBox(height: AppSpacing.s4),
              Container(
                key: const Key('recovery.codes'),
                padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(AppRadius.r2xl),
                  border: Border.all(color: AppColors.border),
                ),
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Wrap(
                    spacing: AppSpacing.s6,
                    runSpacing: AppSpacing.s2,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final code in codes)
                        SelectableText(
                          code,
                          style: const TextStyle(
                            fontFamily: AppFonts.mono,
                            fontWeight: FontWeight.w600,
                            fontSize: AppTextSize.tlg,
                            letterSpacing: 1,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.s3),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('recovery.copy'),
                      icon: const Icon(Icons.copy),
                      label: Text(l10n.recoveryCodesCopy),
                      onPressed: () => unawaited(
                        copyToClipboard(_asText(l10n), l10n.copiedMessage),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s2),
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('recovery.save'),
                      icon: const Icon(Icons.download),
                      label: Text(l10n.recoveryCodesSave),
                      onPressed: () => unawaited(_saveFile(l10n)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s4),
              CheckboxListTile(
                key: const Key('recovery.saved'),
                contentPadding: EdgeInsetsDirectional.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _saved,
                title: Text(l10n.recoveryCodesSaved),
                onChanged: (value) => setState(() => _saved = value ?? false),
              ),
              const SizedBox(height: AppSpacing.s4),
              PrimaryButton(
                key: const Key('recovery.continue'),
                label: l10n.recoveryCodesContinue,
                onPressed: _saved ? _continue : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
