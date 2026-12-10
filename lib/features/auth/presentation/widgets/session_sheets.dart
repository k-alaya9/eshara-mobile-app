import 'package:flutter/material.dart';

import '../../../../core/session/session_events.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';

/// S14: the session ended on the server. One variant per reason; the only way on is signing in again.
Future<void> showSessionEndedSheet(
  BuildContext context,
  SessionEndReason reason,
) {
  return showModalBottomSheet<void>(
    context: context,
    isDismissible: false,
    enableDrag: false,
    builder: (context) => SessionEndedSheet(reason: reason),
  );
}

class SessionEndedSheet extends StatelessWidget {
  const SessionEndedSheet({super.key, required this.reason});

  final SessionEndReason reason;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (icon, title, body, danger) = switch (reason) {
      SessionEndReason.session => (
        Icons.schedule,
        l10n.sessionEndedTitle,
        l10n.sessionEndedBody,
        false,
      ),
      SessionEndReason.revoked => (
        Icons.devices_other_outlined,
        l10n.sessionRevokedTitle,
        l10n.sessionRevokedBody,
        true,
      ),
      SessionEndReason.disabled => (
        Icons.block,
        l10n.sessionDisabledTitle,
        l10n.sessionDisabledBody,
        true,
      ),
      SessionEndReason.company => (
        Icons.business_outlined,
        l10n.sessionCompanyTitle,
        l10n.sessionCompanyBody,
        true,
      ),
      SessionEndReason.passwordChanged => (
        Icons.key_outlined,
        l10n.sessionPasswordTitle,
        l10n.sessionPasswordBody,
        false,
      ),
    };
    return _SheetBody(
      icon: icon,
      iconColor: danger ? FeedbackColors.danger.solid : AppColors.primary,
      iconBackground: danger
          ? FeedbackColors.danger.tint
          : AppColors.primaryTint,
      title: title,
      body: body,
      actions: [
        PrimaryButton(
          label: l10n.signInAgain,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

/// S12: confirms the sign-out. Returns true when the user confirmed.
Future<bool> showLogoutSheet(BuildContext context) async {
  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    builder: (context) {
      final l10n = AppLocalizations.of(context);
      return _SheetBody(
        icon: Icons.logout,
        iconColor: FeedbackColors.danger.solid,
        iconBackground: FeedbackColors.danger.tint,
        title: l10n.logoutTitle,
        body: l10n.logoutBody,
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: FeedbackColors.danger.solid,
            ),
            child: Text(l10n.logoutConfirm),
          ),
          const SizedBox(height: AppSpacing.s2),
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(false),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(AppSizes.button),
            ),
            child: Text(l10n.cancel),
          ),
        ],
      );
    },
  );
  return confirmed ?? false;
}

class _SheetBody extends StatelessWidget {
  const _SheetBody({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.title,
    required this.body,
    required this.actions,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String title;
  final String body;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSizes.pagePadding,
          0,
          AppSizes.pagePadding,
          AppSizes.pagePadding,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: iconBackground,
                    borderRadius: BorderRadius.circular(AppRadius.r2xl),
                  ),
                  child: Icon(icon, color: iconColor),
                ),
                const SizedBox(width: AppSpacing.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.s1),
                      Text(
                        body,
                        style: TextStyle(
                          color: AppColors.textMuted,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s6),
            ...actions,
          ],
        ),
      ),
    );
  }
}
