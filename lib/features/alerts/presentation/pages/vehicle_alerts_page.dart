import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/state/view_status.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../fleet/presentation/controllers/fleet_controller.dart';
import '../../../home/presentation/home_format.dart';
import '../controllers/alerts_feed_controller.dart';
import '../controllers/vehicle_alerts_controller.dart';
import 'alerts_page.dart';

class VehicleAlertsBinding extends Bindings {
  @override
  void dependencies() =>
      Get.lazyPut<VehicleAlertsController>(VehicleAlertsController.new);
}

/// The alerts of one vehicle (M10 «التنبيهات»): the alerts tab's list, filtered on the vehicle, with the same all /
/// critical / unread tabs. An alert opens M15 and is marked read, in this list and in the tab.
class VehicleAlertsPage extends GetView<VehicleAlertsController> {
  const VehicleAlertsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final fleet = Get.isRegistered<FleetController>()
        ? Get.find<FleetController>()
        : null;
    final vehicle = controller.vehicleId == null
        ? null
        : fleet?.vehicle(controller.vehicleId!);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: l10n.back,
          icon: const BackButtonIcon(),
          onPressed: Get.back<void>,
        ),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.vehicleAlertsTitle),
            if (vehicle != null)
              Text(
                vehicle.displayName == vehicle.plate
                    ? vehicle.plate
                    : '${vehicle.plate} · ${vehicle.displayName}',
                style: const TextStyle(
                  color: Color(0xCCFFFFFF),
                  fontSize: AppTextSize.tsm,
                ),
              ),
          ],
        ),
      ),
      body: Obx(() {
        final status = controller.status.value;
        final offline = controller.offline.value;
        final visible = controller.visible;
        final tab = controller.tab.value;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (offline && controller.lastSync.value != null)
              StatusStrip(
                text: l10n.alertsShowingCache(
                  clockTime(controller.lastSync.value!),
                ),
              ),
            Padding(
              padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
              child: SegmentedButton<AlertTab>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: AlertTab.all,
                    label: Text(
                      '${l10n.tabAll} ${controller.items.length}',
                      key: const Key('vehicleAlerts.tab.all'),
                    ),
                  ),
                  ButtonSegment(
                    value: AlertTab.critical,
                    label: Text(
                      '${l10n.tabCritical} ${controller.criticalCount}',
                      key: const Key('vehicleAlerts.tab.critical'),
                    ),
                  ),
                  ButtonSegment(
                    value: AlertTab.unread,
                    label: Text(
                      '${l10n.tabUnread} ${controller.unreadCount}',
                      key: const Key('vehicleAlerts.tab.unread'),
                    ),
                  ),
                ],
                selected: {tab},
                onSelectionChanged: (value) =>
                    controller.tab.value = value.first,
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
                    icon: offline
                        ? Icons.wifi_off_rounded
                        : Icons.error_outline,
                    title: offline
                        ? l10n.splashOfflineTitle
                        : l10n.alertsLoadError,
                    body: controller.failure.value?.requestId == null
                        ? null
                        : l10n.errorReference(
                            controller.failure.value!.requestId!,
                          ),
                    onRetry: controller.load,
                  ),
                  _ when visible.isEmpty => _Message(
                    icon: Icons.notifications_none,
                    title: tab == AlertTab.unread
                        ? l10n.alertsAllRead
                        : l10n.vehicleAlertsEmpty,
                  ),
                  _ => AlertsGroupedList(
                    feed: controller.feed,
                    alerts: visible,
                    loadingMore: controller.loadingMore.value,
                    onLoadMore: () => unawaited(controller.loadMore()),
                    listKey: const Key('vehicleAlerts.list'),
                  ),
                },
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    this.body,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String? body;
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
          body: body,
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
      key: const Key('vehicleAlerts.skeleton'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
      itemCount: 6,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.s3),
      itemBuilder: (_, _) =>
          const SkeletonBox(height: 76, radius: AppRadius.r3xl),
    );
  }
}
