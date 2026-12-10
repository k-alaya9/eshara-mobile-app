import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/state/view_status.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/entities/notification_preferences.dart';
import '../controllers/notification_settings_controller.dart';

class NotificationSettingsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<NotificationSettingsController>(
      NotificationSettingsController.new,
    );
  }
}

/// M25: the kinds of notification this user receives. Saved on the server, so they follow the account.
class NotificationSettingsPage extends GetView<NotificationSettingsController> {
  const NotificationSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.moreNotifications)),
      body: Obx(() {
        final preferences = controller.preferences.value;
        if (controller.status.value == ViewStatus.error) {
          return Center(
            child: StateView(
              icon: Icons.error_outline,
              title: l10n.loginErrorGeneric,
              actions: [
                FilledButton(
                  key: const Key('notifications.retry'),
                  onPressed: controller.load,
                  child: Text(l10n.retry),
                ),
              ],
            ),
          );
        }
        if (preferences == null) {
          return const Center(child: CircularProgressIndicator());
        }
        return _Form(controller: controller, preferences: preferences);
      }),
    );
  }
}

class _Form extends StatelessWidget {
  const _Form({required this.controller, required this.preferences});

  final NotificationSettingsController controller;
  final NotificationPreferences preferences;

  @override
  Widget build(BuildContext context) => Obx(() => _content(context));

  Widget _content(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final saving = controller.saving.value;
    void save(NotificationPreferences next) => unawaited(controller.save(next));

    Widget toggle({
      required String id,
      required IconData icon,
      required String title,
      required String subtitle,
      required bool value,
      required ValueChanged<bool> onChanged,
    }) {
      return SwitchListTile(
        key: Key('notifications.$id'),
        secondary: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        value: value,
        onChanged: saving ? null : onChanged,
      );
    }

    final divider = Divider(height: 1, color: AppColors.divider);
    return ListView(
      padding: const EdgeInsetsDirectional.all(AppSizes.pagePadding),
      children: [
        if (controller.blockedByPhone.value) ...[
          _Message(
            key: const Key('notifications.blocked'),
            icon: Icons.notifications_off_outlined,
            text: l10n.notifyBlockedByPhone,
          ),
          const SizedBox(height: AppSpacing.s4),
        ],
        Material(
          color: AppColors.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.r3xl),
            side: BorderSide(color: AppColors.border),
          ),
          child: Column(
            children: [
              toggle(
                id: 'theft',
                icon: Icons.gpp_maybe_outlined,
                title: l10n.notifyTheft,
                subtitle: l10n.notifyTheftHint,
                value: preferences.theft,
                onChanged: (on) => save(preferences.copyWith(theft: on)),
              ),
              divider,
              toggle(
                id: 'incidents',
                icon: Icons.report_outlined,
                title: l10n.notifyIncidents,
                subtitle: l10n.notifyIncidentsHint,
                value: preferences.incidents,
                onChanged: (on) => save(preferences.copyWith(incidents: on)),
              ),
              divider,
              toggle(
                id: 'commands',
                icon: Icons.settings_remote_outlined,
                title: l10n.notifyCommands,
                subtitle: l10n.notifyCommandsHint,
                value: preferences.commands,
                onChanged: (on) => save(preferences.copyWith(commands: on)),
              ),
              divider,
              toggle(
                id: 'alerts',
                icon: Icons.notifications_none,
                title: l10n.notifyAlerts,
                subtitle: l10n.notifyAlertsHint,
                value: preferences.alerts,
                onChanged: (on) => save(preferences.copyWith(alerts: on)),
              ),
              if (preferences.alerts) ...[
                divider,
                ListTile(
                  leading: const Icon(Icons.tune),
                  title: Text(l10n.notifyMinSeverity),
                  trailing: DropdownButton<AlertSeverityLevel>(
                    key: const Key('notifications.severity'),
                    value: preferences.alertMinSeverity,
                    underline: const SizedBox.shrink(),
                    onChanged: saving
                        ? null
                        : (level) {
                            if (level != null) {
                              save(
                                preferences.copyWith(alertMinSeverity: level),
                              );
                            }
                          },
                    items: [
                      for (final level in AlertSeverityLevel.values)
                        DropdownMenuItem(
                          value: level,
                          child: Text(_severity(l10n, level)),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s5),
        OutlinedButton.icon(
          key: const Key('notifications.test'),
          onPressed: controller.testing.value ? null : controller.sendTest,
          icon: controller.testing.value
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.send_outlined),
          label: Text(l10n.notifyTestButton),
        ),
        if (controller.notice.value case final notice?) ...[
          const SizedBox(height: AppSpacing.s3),
          _Message(
            key: const Key('notifications.notice'),
            icon: notice == NotificationSettingsNotice.testSent
                ? Icons.check_circle_outline
                : Icons.info_outline,
            text: _notice(l10n, notice),
          ),
        ],
      ],
    );
  }

  static String _severity(AppLocalizations l10n, AlertSeverityLevel level) =>
      switch (level) {
        AlertSeverityLevel.low => l10n.notifySeverityLow,
        AlertSeverityLevel.medium => l10n.notifySeverityMedium,
        AlertSeverityLevel.high => l10n.notifySeverityHigh,
        AlertSeverityLevel.critical => l10n.notifySeverityCritical,
      };

  static String _notice(
    AppLocalizations l10n,
    NotificationSettingsNotice notice,
  ) => switch (notice) {
    NotificationSettingsNotice.saveFailed => l10n.notifySaveFailed,
    NotificationSettingsNotice.testSent => l10n.notifyTestSent,
    NotificationSettingsNotice.testDryRun => l10n.notifyTestDryRun,
    NotificationSettingsNotice.testNoDevice => l10n.notifyTestNoDevice,
    NotificationSettingsNotice.testFailed => l10n.notifyTestFailed,
  };
}

class _Message extends StatelessWidget {
  const _Message({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s3),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppRadius.rxl),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: AppSpacing.s2),
          Expanded(
            child: Text(text, style: TextStyle(color: AppColors.textSecondary)),
          ),
        ],
      ),
    );
  }
}
