import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/app_routes.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/brand_header.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../account/presentation/account_pages.dart';
import '../../auth/presentation/controllers/auth_controller.dart';
import '../../home/presentation/home_format.dart';
import '../../auth/presentation/widgets/session_sheets.dart';
import '../../home/presentation/home_controller.dart';
import '../../home/presentation/home_page.dart';
import '../../notifications/presentation/controllers/notification_controller.dart';
import '../../shell/presentation/shell_page.dart';

/// M22: the user and company, then incidents (M17), maintenance (M21), notifications (the alerts tab), profile (M23),
/// settings (M24), the monitoring centre (S08), about (M27) and sign-out (S12), with their counters. Counters over
/// 99 read «99+».
class MorePage extends StatelessWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final home = Get.find<HomeController>();
    final auth = Get.find<AuthController>();

    return Obx(() {
      final snapshot = home.snapshot.value;
      final profileName = auth.current?.profile?.fullName;
      final subtitle = [
        roleLabel(l10n, auth.current?.user),
        ?snapshot?.companyName,
      ].join(' · ');
      return ListView(
        padding: EdgeInsets.zero,
        children: [
          BrandHeader(
            title: l10n.moreTitle,
            child: Material(
              key: const Key('more.profile'),
              color: Colors.white.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(AppRadius.r3xl),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => Get.toNamed<void>(AppRoutes.profile),
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: Colors.white.withValues(alpha: .16),
                        child: Text(
                          initialsOf(profileName),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: AppTextSize.tlg,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s3),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              profileName == null || profileName.isEmpty
                                  ? l10n.moreProfile
                                  : profileName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: AppTextSize.txl,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: .8),
                                fontSize: AppTextSize.tsm,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: Colors.white),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Group(
                  children: [
                    _Item(
                      icon: Icons.shield_outlined,
                      tone: FeedbackColors.warning,
                      title: l10n.moreIncidents,
                      subtitle: snapshot == null || snapshot.openIncidents == 0
                          ? null
                          : l10n.moreIncidentsOpen(snapshot.openIncidents),
                      badge: snapshot?.openIncidents,
                      badgeTone: FeedbackColors.danger,
                      onTap: () => Get.toNamed<void>(AppRoutes.incidents),
                    ),
                    _Item(
                      icon: Icons.build_outlined,
                      tone: FeedbackColors.warning,
                      title: l10n.moreMaintenance,
                      subtitle:
                          snapshot == null || snapshot.overdueMaintenance == 0
                          ? null
                          : l10n.moreMaintenanceOverdue(
                              snapshot.overdueMaintenance,
                            ),
                      onTap: () => Get.toNamed<void>(AppRoutes.maintenance),
                    ),
                    _Item(
                      key: const Key('more.notifications'),
                      icon: Icons.notifications_none,
                      tone: FeedbackColors.info,
                      title: l10n.moreNotifications,
                      // The notification centre's own unread count; without it (tests, no binding) the open alerts.
                      badge: Get.isRegistered<NotificationController>()
                          ? Get.find<NotificationController>().unread.value
                          : snapshot?.openAlerts,
                      badgeTone: FeedbackColors.info,
                      onTap: () {
                        if (Get.isRegistered<NotificationController>()) {
                          Get.toNamed<void>(AppRoutes.notifications);
                        } else {
                          Get.find<ShellController>().select(3);
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s4),
                _Group(
                  children: [
                    _Item(
                      key: const Key('more.settings'),
                      icon: Icons.settings_outlined,
                      tone: FeedbackColors.neutral,
                      title: l10n.moreSettings,
                      subtitle: l10n.moreSettingsSubtitle,
                      onTap: () => Get.toNamed<void>(AppRoutes.settings),
                    ),
                    _Item(
                      icon: Icons.phone_outlined,
                      tone: FeedbackColors.success,
                      title: l10n.moreContact,
                      subtitle: '24/7',
                      onTap: () => unawaited(showMonitoringSheet(context)),
                    ),
                    _Item(
                      key: const Key('more.about'),
                      icon: Icons.info_outline,
                      tone: FeedbackColors.neutral,
                      title: l10n.moreAbout,
                      onTap: () => Get.toNamed<void>(AppRoutes.about),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s4),
                _Group(
                  children: [
                    _Item(
                      key: const Key('more.logout'),
                      icon: Icons.logout,
                      tone: FeedbackColors.danger,
                      title: l10n.moreLogout,
                      danger: true,
                      onTap: () async {
                        if (await showLogoutSheet(context)) {
                          await Get.find<ShellController>().signOut();
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    });
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    // A Material, not a coloured box: the rows' ink splashes paint on it.
    return Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.r3xl),
        side: BorderSide(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, color: AppColors.divider),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    super.key,
    required this.icon,
    required this.tone,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.badge,
    this.badgeTone,
    this.danger = false,
  });

  final IconData icon;
  final StatusColor tone;
  final String title;
  final String? subtitle;
  final int? badge;
  final StatusColor? badgeTone;
  final bool danger;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final count = badge ?? 0;
    return ListTile(
      minTileHeight: 64,
      onTap: onTap,
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: tone.tint,
          borderRadius: BorderRadius.circular(AppRadius.rxl),
        ),
        child: Icon(icon, color: tone.ink, size: 22),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: danger ? FeedbackColors.danger.ink : AppColors.text,
        ),
      ),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: danger
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (count > 0)
                  Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSpacing.s2,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: (badgeTone ?? tone).tint,
                      borderRadius: BorderRadius.circular(AppRadius.rmd),
                    ),
                    child: Text(
                      count > 99 ? '99+' : '$count',
                      style: TextStyle(
                        color: (badgeTone ?? tone).ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                const SizedBox(width: AppSpacing.s2),
                Icon(Icons.chevron_right, color: AppColors.textMuted),
              ],
            ),
    );
  }
}
