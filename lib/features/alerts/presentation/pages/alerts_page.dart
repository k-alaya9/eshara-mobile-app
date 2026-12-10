import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/app_routes.dart';
import '../../../../core/state/view_status.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/brand_header.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../fleet/presentation/controllers/fleet_controller.dart';
import '../../../home/presentation/home_format.dart';
import '../../domain/entities/alert.dart';
import '../controllers/alerts_feed_controller.dart';
import '../widgets/alert_format.dart';

/// M14: the company's alerts, grouped by day, with the all / critical / unread tabs.
class AlertsPage extends GetView<AlertsFeedController> {
  const AlertsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Obx(() {
      final status = controller.status.value;
      final visible = controller.visible;
      final offline = controller.offline.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BrandHeader(
            title: l10n.alertsTitle,
            trailing: BrandHeaderAction(
              key: const Key('alerts.markAll'),
              icon: Icons.done_all_rounded,
              label: l10n.markAllRead,
              onPressed: offline || controller.unreadCount == 0
                  ? null
                  : () => unawaited(controller.markAllRead()),
            ),
            child: BrandTabs<AlertTab>(
              keyPrefix: 'alerts.tab.',
              selected: controller.tab.value,
              onSelected: (tab) => controller.tab.value = tab,
              tabs: [
                (AlertTab.all, '${l10n.tabAll} ${controller.items.length}'),
                (
                  AlertTab.critical,
                  '${l10n.tabCritical} ${controller.criticalCount}',
                ),
                (
                  AlertTab.unread,
                  '${l10n.tabUnread} ${controller.unreadCount}',
                ),
              ],
            ),
          ),
          if (offline && controller.lastSync.value != null)
            StatusStrip(
              text: l10n.alertsShowingCache(
                clockTime(controller.lastSync.value!),
              ),
            ),
          if (status == ViewStatus.refreshing)
            const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: RefreshIndicator(
              onRefresh: controller.load,
              child: switch (status) {
                ViewStatus.loading || ViewStatus.idle
                    when controller.items.isEmpty =>
                  const _Skeleton(),
                ViewStatus.error when controller.items.isEmpty => _Message(
                  icon: offline ? Icons.wifi_off_rounded : Icons.error_outline,
                  title: offline
                      ? l10n.splashOfflineTitle
                      : l10n.alertsLoadError,
                  reference: controller.failure.value?.requestId,
                  onRetry: controller.load,
                ),
                _ when visible.isEmpty => _Message(
                  icon: Icons.notifications_none,
                  title: controller.tab.value == AlertTab.unread
                      ? l10n.alertsAllRead
                      : l10n.alertsEmpty,
                ),
                _ => AlertsGroupedList(
                  feed: controller,
                  alerts: visible,
                  loadingMore: controller.loadingMore.value,
                  onLoadMore: () => unawaited(controller.loadMore()),
                ),
              },
            ),
          ),
        ],
      );
    });
  }
}

/// The alerts grouped by day, each group a card of [AlertRow]s. Shared by the alerts tab and the alerts of one vehicle;
/// [feed] owns the read state, [onLoadMore] is called when the end is near.
class AlertsGroupedList extends StatelessWidget {
  const AlertsGroupedList({
    super.key,
    required this.feed,
    required this.alerts,
    required this.loadingMore,
    required this.onLoadMore,
    this.listKey = const Key('alerts.list'),
  });

  final AlertsFeedController feed;
  final List<AlertOccurrence> alerts;
  final bool loadingMore;
  final VoidCallback onLoadMore;
  final Key listKey;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();
    final groups = <String, List<AlertOccurrence>>{};
    for (final alert in alerts) {
      final at = alert.detectedAt;
      final label = at == null ? l10n.noValue : dayLabel(l10n, at, now);
      (groups[label] ??= []).add(alert);
    }
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.extentAfter < 400) {
          onLoadMore();
        }
        return false;
      },
      child: ListView(
        key: listKey,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.s4,
          AppSpacing.s3,
          AppSpacing.s4,
          AppSpacing.s6,
        ),
        children: [
          for (final MapEntry(key: label, value: group) in groups.entries) ...[
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                vertical: AppSpacing.s2,
              ),
              child: Text(
                label,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Material(
              color: AppColors.surface,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.r3xl),
                side: BorderSide(color: AppColors.border),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < group.length; i++) ...[
                    if (i > 0) Divider(height: 1, color: AppColors.divider),
                    AlertRow(alert: group[i], controller: feed),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s3),
          ],
          if (loadingMore)
            const Padding(
              padding: EdgeInsetsDirectional.all(AppSpacing.s3),
              child: SkeletonBox(height: 72, radius: AppRadius.r3xl),
            ),
        ],
      ),
    );
  }
}

/// One alert: type icon in its severity's colours, title, severity · plate · state, time, unread dot.
class AlertRow extends StatelessWidget {
  const AlertRow({super.key, required this.alert, required this.controller});

  final AlertOccurrence alert;
  final AlertsFeedController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final unread = controller.isUnread(alert);
    final fresh = controller.freshIds.contains(alert.id);
    final colors = severityColors(alert.severity?.toUpperCase());
    final fleet = Get.isRegistered<FleetController>()
        ? Get.find<FleetController>()
        : null;
    final plate = alert.vehicleId == null
        ? null
        : fleet?.vehicle(alert.vehicleId!)?.plate;
    final count = alert.occurrenceCount;
    return Material(
      key: Key('alert-${alert.id}'),
      color: fresh ? AppColors.primarySoft : AppColors.surface,
      child: InkWell(
        onTap: () {
          unawaited(controller.markRead(alert.id));
          unawaited(
            Get.toNamed<void>(AppRoutes.alertDetails, arguments: alert.id),
          );
        },
        child: Padding(
          padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: colors.tint == colors.solid
                      ? FeedbackColors.danger.tint
                      : colors.tint,
                  borderRadius: BorderRadius.circular(AppRadius.r2xl),
                ),
                child: Icon(alertIcon(alert.code), color: colors.solid),
              ),
              const SizedBox(width: AppSpacing.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      count > 1
                          ? '${alertTitle(l10n, alert, controller.typeNames)} '
                                '${l10n.repeatValue(count)}'
                          : alertTitle(l10n, alert, controller.typeNames),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: unread ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      spacing: AppSpacing.s1_5,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SeverityBadge(severity: alert.severity),
                        if (plate != null)
                          Text(
                            plate,
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              fontFamily: AppFonts.mono,
                              fontFamilyFallback: AppFonts.monoFallback,
                              color: AppColors.textMuted,
                            ),
                          ),
                        Text(
                          '· ${alertStatusLabel(l10n, alert)}',
                          style: TextStyle(color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s2),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (alert.detectedAt case final at?)
                    Text(
                      clockTime(at),
                      style: TextStyle(
                        fontFamily: AppFonts.mono,
                        fontFamilyFallback: AppFonts.monoFallback,
                        color: AppColors.textMuted,
                      ),
                    ),
                  if (unread)
                    Semantics(
                      label: l10n.unreadLabel,
                      child: Container(
                        key: Key('unread-${alert.id}'),
                        margin: const EdgeInsetsDirectional.only(top: 8),
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    this.reference,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String? reference;
  final Future<void> Function()? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: AppSpacing.s12),
        StateView(
          icon: icon,
          title: title,
          body: reference == null ? null : l10n.errorReference(reference!),
          actions: [
            if (onRetry != null)
              OutlinedButton(
                onPressed: () => unawaited(onRetry!()),
                child: Text(l10n.retry),
              ),
          ],
        ),
      ],
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      key: const Key('alerts.skeleton'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
      itemCount: 6,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.s3),
      itemBuilder: (_, _) =>
          const SkeletonBox(height: 76, radius: AppRadius.r3xl),
    );
  }
}
