import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';

import '../../../app/app_routes.dart';
import '../../../core/config/app_config.dart';
import '../../../core/map/map_view.dart';
import '../../../core/realtime/realtime_client.dart';
import '../../../core/state/view_status.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../alerts/presentation/controllers/alerts_feed_controller.dart';
import '../../auth/presentation/controllers/auth_controller.dart';
import '../../auth/presentation/pages/login_page.dart';
import '../../fleet/domain/entities/fleet_vehicle.dart';
import '../../fleet/presentation/controllers/fleet_controller.dart';
import '../../fleet/presentation/pages/vehicles_page.dart';
import '../../fleet/presentation/widgets/vehicle_widgets.dart';
import '../../maintenance/domain/maintenance.dart';
import '../../shell/presentation/shell_page.dart';
import '../domain/home_snapshot.dart';
import 'home_controller.dart';
import 'home_format.dart';

/// The colour of each vehicle state on the home (the status bar, the chips and the map pins).
Color statusColor(VehicleLiveStatus status) => switch (status) {
  VehicleLiveStatus.moving => VehicleStatusColors.moving.solid,
  VehicleLiveStatus.stopped => VehicleStatusColors.stopped.solid,
  VehicleLiveStatus.idle => VehicleStatusColors.idle.solid,
  VehicleLiveStatus.offline => VehicleStatusColors.offline.solid,
  VehicleLiveStatus.alert => VehicleStatusColors.alert.solid,
  VehicleLiveStatus.stolen => VehicleStatusColors.stolen.solid,
};

ShellController? get _shell =>
    Get.isRegistered<ShellController>() ? Get.find<ShellController>() : null;

FleetController? get _fleet =>
    Get.isRegistered<FleetController>() ? Get.find<FleetController>() : null;

/// Opens the vehicles tab, filtered on [status] (null: all of them).
void openVehicles(VehicleLiveStatus? status) {
  if (Get.isRegistered<VehicleBrowseController>()) {
    final browse = Get.find<VehicleBrowseController>();
    browse.filter.value = browse.filter.value.withStatuses({?status});
  }
  _shell?.select(2);
}

/// M07: the company's fleet at a glance. A brand header with the fleet split by state (each state opens the filtered
/// list), then what needs the user now: an open theft or incident, the open alerts / incidents / overdue service, a
/// live map of the fleet, the vehicles on the road, the latest alerts and what is due. Everything shown comes from the
/// server or the live positions; nothing is invented when a source is empty.
class HomePage extends GetView<HomeController> {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Obx(() {
        final snapshot = controller.snapshot.value;
        final status = controller.status.value;
        return Stack(
          children: [
            Positioned.fill(
              child: RefreshIndicator(
                onRefresh: controller.refreshHome,
                child: snapshot == null
                    ? (status == ViewStatus.error
                          ? SafeArea(
                              child: _FailedFirstLoad(controller: controller),
                            )
                          : const SafeArea(child: _HomeSkeleton()))
                    : _HomeContent(controller: controller, snapshot: snapshot),
              ),
            ),
            if (status == ViewStatus.refreshing)
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: LinearProgressIndicator(minHeight: 2),
              ),
          ],
        );
      }),
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent({required this.controller, required this.snapshot});

  final HomeController controller;
  final HomeSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final showError =
        controller.failure.value != null && !controller.offline.value;
    final synced = controller.lastSync.value;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      children: [
        _Hero(snapshot: snapshot),
        // Everything below rides up over the header's rounded edge.
        Transform.translate(
          offset: const Offset(0, -28),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.s4,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (snapshot.banner case final banner?) ...[
                  _UrgentCard(banner: banner),
                  const SizedBox(height: AppSpacing.s3),
                ],
                _PulseRow(snapshot: snapshot),
                if (controller.offline.value) ...[
                  const SizedBox(height: AppSpacing.s3),
                  StatusStrip(
                    text: synced == null
                        ? l10n.offlineBannerNoTime
                        : l10n.offlineBanner(clockTime(synced)),
                  ),
                ] else if (controller.isStale) ...[
                  const SizedBox(height: AppSpacing.s3),
                  StatusStrip(
                    warning: true,
                    text: l10n.staleBanner(clockTime(synced!)),
                  ),
                ],
                if (showError) ...[
                  const SizedBox(height: AppSpacing.s3),
                  InlineMessage(
                    text: l10n.homeLoadError,
                    tone: MessageTone.warning,
                    reference: controller.failure.value?.requestId,
                  ),
                ],
                if (_fleet case final fleet?) ...[
                  const SizedBox(height: AppSpacing.s6),
                  _SectionTitle(
                    title: l10n.homeLiveMap,
                    action: l10n.openMap,
                    onAction: () => _shell?.select(1),
                  ),
                  const SizedBox(height: AppSpacing.s3),
                  _MapPreview(fleet: fleet),
                  _OnTheRoad(fleet: fleet),
                ],
                if (snapshot.allClear) ...[
                  const SizedBox(height: AppSpacing.s6),
                  _AllClear(),
                ] else ...[
                  if (snapshot.alerts.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.s6),
                    _SectionTitle(
                      title: l10n.latestAlerts,
                      action: l10n.seeAll,
                      onAction: () => _shell?.select(3),
                    ),
                    const SizedBox(height: AppSpacing.s3),
                    _Card(
                      children: [
                        for (final alert in snapshot.alerts)
                          _AlertRow(alert: alert),
                      ],
                    ),
                  ],
                  if (snapshot.attention.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.s6),
                    _SectionTitle(
                      title: l10n.needsAttention,
                      action: l10n.seeAll,
                      onAction: () => Get.toNamed<void>(AppRoutes.maintenance),
                    ),
                    const SizedBox(height: AppSpacing.s3),
                    for (final item in snapshot.attention) ...[
                      _AttentionRow(item: item),
                      const SizedBox(height: AppSpacing.s2),
                    ],
                  ],
                ],
                const SizedBox(height: AppSpacing.s5),
                const _MonitoringCard(),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The brand header: who and where, the live link, the bell, and the fleet split by state.
class _Hero extends StatelessWidget {
  const _Hero({required this.snapshot});

  final HomeSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final profile = Get.isRegistered<AuthController>()
        ? Get.find<AuthController>().current?.profile
        : null;
    final initials = initialsOf(
      profile?.fullName.isNotEmpty == true
          ? profile!.fullName
          : snapshot.firstName,
    );
    final name = snapshot.firstName;
    final total = snapshot.totalVehicles;
    final moving = snapshot.count(VehicleLiveStatus.moving);
    // A stolen vehicle is counted under «alarm», so the parts add up to the total (M07).
    final parts = [
      (VehicleLiveStatus.moving, l10n.statusMoving, moving),
      (
        VehicleLiveStatus.stopped,
        l10n.statusStopped,
        snapshot.count(VehicleLiveStatus.stopped),
      ),
      (
        VehicleLiveStatus.idle,
        l10n.statusIdle,
        snapshot.count(VehicleLiveStatus.idle),
      ),
      (
        VehicleLiveStatus.offline,
        l10n.statusOffline,
        snapshot.count(VehicleLiveStatus.offline),
      ),
      (
        VehicleLiveStatus.alert,
        l10n.statusAlert,
        snapshot.count(VehicleLiveStatus.alert) +
            snapshot.count(VehicleLiveStatus.stolen),
      ),
    ];
    return Container(
      key: const Key('home.hero'),
      padding: EdgeInsetsDirectional.fromSTEB(
        AppSpacing.s4,
        MediaQuery.paddingOf(context).top + AppSpacing.s3,
        AppSpacing.s4,
        AppSpacing.s4 + 28,
      ),
      decoration: BoxDecoration(
        color: AppColors.brand,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: Colors.white.withValues(alpha: .16),
                child: Text(
                  initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name == null || name.isEmpty
                          ? l10n.homeGreetingNoName
                          : l10n.homeGreeting(name),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .75),
                        fontSize: AppTextSize.tsm,
                      ),
                    ),
                    if (snapshot.companyName case final company?)
                      Text(
                        company,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: AppTextSize.txl,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
              ),
              const _LivePill(),
              const SizedBox(width: AppSpacing.s2),
              _Bell(fallback: snapshot.openAlerts),
            ],
          ),
          const SizedBox(height: AppSpacing.s5),
          Semantics(
            label: '$total ${l10n.homeVehiclesUnit}',
            child: InkWell(
              key: const Key('home.total'),
              onTap: () => openVehicles(null),
              borderRadius: BorderRadius.circular(AppRadius.rxl),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '$total',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 44,
                      height: 1.1,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s2),
                  Text(
                    l10n.homeVehiclesUnit,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: .8),
                      fontSize: AppTextSize.tlg,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Text(
            moving == 0 ? l10n.homeNoneMoving : l10n.homeMovingNow(moving),
            style: TextStyle(color: Colors.white.withValues(alpha: .75)),
          ),
          const SizedBox(height: AppSpacing.s3),
          _StatusBar(parts: [for (final p in parts) (p.$1, p.$3)]),
          const SizedBox(height: AppSpacing.s3),
          Wrap(
            spacing: AppSpacing.s2,
            runSpacing: AppSpacing.s2,
            children: [
              for (final (status, label, count) in parts)
                _StatusChip(status: status, label: label, count: count),
            ],
          ),
        ],
      ),
    );
  }
}

class _LivePill extends StatelessWidget {
  const _LivePill();

  @override
  Widget build(BuildContext context) {
    final fleet = _fleet;
    if (fleet == null) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    return Obx(() {
      final live = fleet.connection.value == RealtimeState.live;
      return Container(
        key: const Key('home.live'),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpacing.s2_5,
          vertical: AppSpacing.s1,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .14),
          borderRadius: BorderRadius.circular(AppRadius.rfull),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: live
                    ? const Color(0xFF4ADE80)
                    : FeedbackColors.warning.solid,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppSpacing.s1_5),
            Text(
              live ? l10n.liveBadge : l10n.mapReconnecting,
              style: const TextStyle(
                color: Colors.white,
                fontSize: AppTextSize.txs,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    });
  }
}

class _Bell extends StatelessWidget {
  const _Bell({required this.fallback});

  final int fallback;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final unread = Get.isRegistered<AlertsFeedController>()
        ? Get.find<AlertsFeedController>().unreadCount
        : fallback;
    return Semantics(
      button: true,
      label: l10n.notificationsLabel(unread),
      child: Material(
        color: Colors.white.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(AppRadius.rxl),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.rxl),
          onTap: () => _shell?.select(3),
          child: SizedBox.square(
            dimension: AppSizes.touchTarget,
            child: Badge(
              isLabelVisible: unread > 0,
              smallSize: 9,
              backgroundColor: const Color(0xFFFF6B6B),
              alignment: AlignmentDirectional.topEnd,
              offset: const Offset(-10, 10),
              child: const Center(
                child: Icon(
                  Icons.notifications_none_rounded,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The fleet in one bar: each state's share of the vehicles.
class _StatusBar extends StatelessWidget {
  const _StatusBar({required this.parts});

  final List<(VehicleLiveStatus, int)> parts;

  @override
  Widget build(BuildContext context) {
    final shown = [
      for (final part in parts)
        if (part.$2 > 0) part,
    ];
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.rfull),
      child: SizedBox(
        height: 10,
        child: shown.isEmpty
            ? ColoredBox(color: Colors.white.withValues(alpha: .2))
            : Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, (status, count)) in shown.indexed) ...[
                    if (index > 0) const SizedBox(width: 2),
                    Expanded(
                      flex: count,
                      child: ColoredBox(color: statusColor(status)),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.status,
    required this.label,
    required this.count,
  });

  final VehicleLiveStatus status;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$label $count',
      excludeSemantics: true,
      child: Material(
        key: Key('home.status.${status.name}'),
        color: Colors.white.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(AppRadius.rfull),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.rfull),
          onTap: () => openVehicles(status),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.s3,
              vertical: AppSpacing.s1_5,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: statusColor(status),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1),
                  ),
                ),
                const SizedBox(width: AppSpacing.s1_5),
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .85),
                    fontSize: AppTextSize.tsm,
                  ),
                ),
                const SizedBox(width: AppSpacing.s1_5),
                Text(
                  '$count',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: AppTextSize.tsm,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The open theft or incident, on top of everything else.
class _UrgentCard extends StatelessWidget {
  const _UrgentCard({required this.banner});

  final HomeIncidentBanner banner;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final background = banner.theft
        ? VehicleStatusColors.stolen.solid
        : FeedbackColors.danger.solid;
    final vehicle = [
      ?banner.vehiclePlate,
      if (banner.vehicleName != banner.vehiclePlate) ?banner.vehicleName,
      if (banner.detectedAt case final at?) since(l10n, at),
    ].join(' · ');
    return Material(
      key: const Key('home.incidentBanner'),
      color: background,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => banner.theft && banner.vehicleId != null
            ? Get.toNamed<void>(
                AppRoutes.theftActive,
                arguments: banner.vehicleId,
              )
            : Get.toNamed<void>(
                AppRoutes.incident,
                arguments: banner.incidentId,
              ),
        child: Padding(
          padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .16),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.gpp_maybe_outlined,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: AppSpacing.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      banner.theft ? l10n.theftActive : l10n.incidentOpen,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: AppTextSize.tlg,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (vehicle.isNotEmpty)
                      Text(
                        vehicle,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: .8),
                          fontSize: AppTextSize.tsm,
                        ),
                      ),
                    Text(
                      l10n.incidentStatusLine(
                        incidentStatusLabel(l10n, banner.statusRaw),
                      ),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .9),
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
    );
  }
}

/// What waits for the user: open alerts, open incidents, overdue service. Each opens its screen.
class _PulseRow extends StatelessWidget {
  const _PulseRow({required this.snapshot});

  final HomeSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final unread = Get.isRegistered<AlertsFeedController>()
        ? Get.find<AlertsFeedController>().unreadCount
        : snapshot.openAlerts;
    final tiles = [
      (
        'alerts',
        Icons.notifications_none_rounded,
        FeedbackColors.info,
        unread,
        l10n.pulseAlerts,
        () => _shell?.select(3),
      ),
      (
        'incidents',
        Icons.shield_outlined,
        FeedbackColors.danger,
        snapshot.openIncidents,
        l10n.pulseIncidents,
        () => Get.toNamed<void>(AppRoutes.incidents),
      ),
      (
        'maintenance',
        Icons.build_outlined,
        FeedbackColors.warning,
        snapshot.overdueMaintenance,
        l10n.pulseMaintenance,
        () => Get.toNamed<void>(
          AppRoutes.maintenance,
          arguments: MaintenanceStage.overdue,
        ),
      ),
    ];
    return Row(
      children: [
        for (final (index, (id, icon, tone, count, label, onTap))
            in tiles.indexed) ...[
          if (index > 0) const SizedBox(width: AppSpacing.s2),
          Expanded(
            child: Material(
              key: Key('home.pulse.$id'),
              color: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: AppColors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(AppSpacing.s3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: count > 0 ? tone.tint : AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(AppRadius.rlg),
                        ),
                        child: Icon(
                          icon,
                          size: 19,
                          color: count > 0 ? tone.ink : AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s2),
                      Text(
                        '$count',
                        style: TextStyle(
                          fontSize: AppTextSize.t3xl,
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                          color: count > 0
                              ? AppColors.text
                              : AppColors.textMuted,
                        ),
                      ),
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: AppTextSize.txs,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// The fleet on a small map, live; a tap opens the map tab.
class _MapPreview extends StatelessWidget {
  const _MapPreview({required this.fleet});

  final FleetController fleet;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Obx(() {
      final now = fleet.now.value;
      final vehicles = [
        for (final v in fleet.vehicles.values)
          if (v.hasPosition) v,
      ];
      final points = [
        for (final v in vehicles) LatLng(v.latitude!, v.longitude!),
      ];
      final newest = vehicles
          .map((v) => v.lastFixAt)
          .whereType<DateTime>()
          .fold<DateTime?>(null, (a, b) => a == null || b.isAfter(a) ? b : a);
      final live = fleet.connection.value == RealtimeState.live;
      return Material(
        key: const Key('home.map'),
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _shell?.select(1),
          child: SizedBox(
            height: 190,
            child: points.isEmpty
                ? Center(
                    child: Text(
                      l10n.homeNoPositions,
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  )
                : Stack(
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          child: MapView(
                            initialCenter: points.first,
                            initialZoom: 11,
                            interactive: false,
                            layers: [
                              if (points.length > 1)
                                _FitAll(coordinates: points),
                              ClusteredPinLayer(
                                cellSize: 48,
                                pins: [
                                  for (final v in vehicles)
                                    MapPin(
                                      id: v.id,
                                      point: LatLng(v.latitude!, v.longitude!),
                                      size: 30,
                                      clusterable:
                                          v.statusAt(now) !=
                                          VehicleLiveStatus.stolen,
                                      child: VehicleMarker(
                                        status: v.statusAt(now),
                                        heading: v.heading,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      PositionedDirectional(
                        bottom: AppSpacing.s3,
                        start: AppSpacing.s3,
                        child: Container(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: AppSpacing.s2_5,
                            vertical: AppSpacing.s1,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(
                              AppRadius.rfull,
                            ),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: live
                                      ? VehicleStatusColors.moving.solid
                                      : VehicleStatusColors.offline.solid,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.s1_5),
                              Text(
                                newest == null
                                    ? l10n.liveBadge
                                    : l10n.mapUpdated(since(l10n, newest)),
                                style: const TextStyle(
                                  fontSize: AppTextSize.txs,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      PositionedDirectional(
                        top: AppSpacing.s3,
                        end: AppSpacing.s3,
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(AppRadius.rlg),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Icon(
                            Icons.open_in_full_rounded,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      );
    });
  }
}

/// Frames every vehicle once, when the small map is first laid out.
class _FitAll extends StatefulWidget {
  const _FitAll({required this.coordinates});

  final List<LatLng> coordinates;

  @override
  State<_FitAll> createState() => _FitAllState();
}

class _FitAllState extends State<_FitAll> {
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    if (!_done) {
      _done = true;
      final map = MapController.maybeOf(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        try {
          map?.fitCamera(
            CameraFit.coordinates(
              coordinates: widget.coordinates,
              padding: const EdgeInsets.all(36),
              maxZoom: 14,
            ),
          );
        } on Object {
          // Not laid out yet: the map stays on its first centre.
        }
      });
    }
    return const SizedBox.shrink();
  }
}

/// The vehicles moving now, fastest first; each opens its details.
class _OnTheRoad extends StatelessWidget {
  const _OnTheRoad({required this.fleet});

  final FleetController fleet;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Obx(() {
      final now = fleet.now.value;
      final moving = [
        for (final v in fleet.vehicles.values)
          if (v.statusAt(now) == VehicleLiveStatus.moving) v,
      ]..sort((a, b) => (b.speedKmh ?? 0).compareTo(a.speedKmh ?? 0));
      if (moving.isEmpty) {
        return const SizedBox.shrink();
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpacing.s6),
          _SectionTitle(
            title: l10n.onTheRoad,
            action: l10n.seeAll,
            onAction: () => openVehicles(VehicleLiveStatus.moving),
          ),
          const SizedBox(height: AppSpacing.s3),
          SizedBox(
            height: 124,
            child: ListView.separated(
              key: const Key('home.onTheRoad'),
              scrollDirection: Axis.horizontal,
              itemCount: moving.length > 8 ? 8 : moving.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.s2),
              itemBuilder: (context, index) =>
                  _MovingCard(vehicle: moving[index]),
            ),
          ),
        ],
      );
    });
  }
}

class _MovingCard extends StatelessWidget {
  const _MovingCard({required this.vehicle});

  final FleetVehicle vehicle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final speed = vehicle.speedKmh?.round();
    return SizedBox(
      width: 164,
      child: Material(
        key: Key('home.moving.${vehicle.id}'),
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Get.toNamed<void>(
            AppRoutes.vehicleDetails,
            arguments: vehicle.id,
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.all(AppSpacing.s3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: VehicleStatusColors.moving.solid,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s1_5),
                    Expanded(
                      child: Text(
                        vehicle.plate,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.start,
                        style: const TextStyle(
                          fontFamily: AppFonts.mono,
                          fontFamilyFallback: AppFonts.monoFallback,
                          fontWeight: FontWeight.w600,
                          fontSize: AppTextSize.tsm,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  vehicle.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: AppTextSize.txs,
                  ),
                ),
                const Spacer(),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      speed == null ? l10n.noValue : '$speed',
                      style: const TextStyle(
                        fontSize: AppTextSize.t3xl,
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s1),
                    Text(
                      l10n.speedUnit,
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: AppTextSize.txs,
                      ),
                    ),
                  ],
                ),
                if (vehicle.driverName case final driver?)
                  Text(
                    driver,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: AppTextSize.txs,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: AppTextSize.tlg,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (action != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.s2,
              ),
            ),
            child: Text(action!),
          ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: AppSpacing.s4,
                endIndent: AppSpacing.s4,
                color: AppColors.divider,
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _AlertRow extends StatelessWidget {
  const _AlertRow({required this.alert});

  final HomeAlertItem alert;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = severityColors(alert.severity);
    final subtitle = [
      ?alert.vehiclePlate,
      severityLabel(l10n, alert.severity),
    ].join(' · ');
    return InkWell(
      key: Key('home.alert.${alert.id}'),
      onTap: () =>
          Get.toNamed<void>(AppRoutes.alertDetails, arguments: alert.id),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 68),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.s4,
            vertical: AppSpacing.s3,
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors.tint == colors.solid
                      ? FeedbackColors.danger.tint
                      : colors.tint,
                  borderRadius: BorderRadius.circular(AppRadius.rxl),
                ),
                child: Icon(
                  Icons.warning_amber_rounded,
                  size: 20,
                  color: colors.solid,
                ),
              ),
              const SizedBox(width: AppSpacing.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      alert.typeName ?? alert.code,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: AppTextSize.tsm,
                      ),
                    ),
                  ],
                ),
              ),
              if (alert.detectedAt case final at?)
                Text(
                  alertTime(l10n, at),
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontFamily: AppFonts.mono,
                    fontFamilyFallback: AppFonts.monoFallback,
                    fontSize: AppTextSize.tsm,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AttentionRow extends StatelessWidget {
  const _AttentionRow({required this.item});

  final HomeAttentionItem item;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final maintenance = item.kind == AttentionKind.maintenance;
    final (title, subtitle, badge, badgeColors) = maintenance
        ? (
            [
              item.itemName ?? maintenanceLabel(l10n, item.maintenanceType),
              item.vehicleName ?? item.vehiclePlate,
            ].whereType<String>().join(' — '),
            maintenanceRemaining(l10n, item),
            item.overdue ? l10n.badgeOverdue : l10n.badgeDueSoon,
            item.overdue ? FeedbackColors.danger : FeedbackColors.warning,
          )
        : (
            [
              documentLabel(l10n, item.documentType),
              item.vehiclePlate,
            ].whereType<String>().join(' '),
            item.expiresAt == null
                ? null
                : l10n.documentExpires(isoDay(item.expiresAt!)),
            l10n.daysCount(item.remainingDays ?? 0),
            FeedbackColors.warning,
          );
    // M21 rule 4: a reminder opens the maintenance screen on its tab.
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('home.attention.${item.kind.name}.${item.vehiclePlate}'),
        onTap: () => Get.toNamed<void>(
          AppRoutes.maintenance,
          arguments: maintenance
              ? (item.overdue ? MaintenanceStage.overdue : MaintenanceStage.due)
              : null,
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.all(AppSpacing.s3_5),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppRadius.rxl),
                ),
                child: Icon(
                  maintenance
                      ? Icons.build_outlined
                      : Icons.description_outlined,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: AppSpacing.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: AppTextSize.tsm,
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacing.s2_5,
                  vertical: AppSpacing.s1,
                ),
                decoration: BoxDecoration(
                  color: badgeColors.tint,
                  borderRadius: BorderRadius.circular(AppRadius.rfull),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    color: badgeColors.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: AppTextSize.txs,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AllClear extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      key: const Key('home.allClear'),
      padding: const EdgeInsetsDirectional.all(AppSpacing.s5),
      decoration: BoxDecoration(
        color: FeedbackColors.success.tint,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(Icons.verified_outlined, color: FeedbackColors.success.ink),
          const SizedBox(width: AppSpacing.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.allClearTitle,
                  style: TextStyle(
                    color: FeedbackColors.success.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  l10n.allClearBody,
                  style: TextStyle(color: FeedbackColors.success.ink),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The monitoring centre, one tap away.
class _MonitoringCard extends StatelessWidget {
  const _MonitoringCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s3_5),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primaryTint),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primaryTint,
              borderRadius: BorderRadius.circular(AppRadius.rxl),
            ),
            child: Icon(Icons.support_agent_rounded, color: AppColors.primary),
          ),
          const SizedBox(width: AppSpacing.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.monitoringAllDay,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  l10n.homeMonitoringBody,
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: AppTextSize.tsm,
                  ),
                ),
              ],
            ),
          ),
          FilledButton.icon(
            key: const Key('home.contactMonitoring'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, AppSizes.touchTarget),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.s4,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.rxl),
              ),
            ),
            icon: const Icon(Icons.phone_rounded, size: 18),
            label: Text(l10n.callShort),
            onPressed: () => unawaited(showMonitoringSheet(context)),
          ),
        ],
      ),
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('home.skeleton'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
      children: [
        const SkeletonBox(height: 220, radius: 28),
        const SizedBox(height: AppSpacing.s4),
        const Row(
          children: [
            Expanded(child: SkeletonBox(height: 104, radius: 18)),
            SizedBox(width: AppSpacing.s2),
            Expanded(child: SkeletonBox(height: 104, radius: 18)),
            SizedBox(width: AppSpacing.s2),
            Expanded(child: SkeletonBox(height: 104, radius: 18)),
          ],
        ),
        const SizedBox(height: AppSpacing.s6),
        const SkeletonBox(height: 190, radius: 20),
        const SizedBox(height: AppSpacing.s6),
        for (var i = 0; i < 3; i++) ...[
          const SkeletonBox(height: 68, radius: 18),
          const SizedBox(height: AppSpacing.s2),
        ],
      ],
    );
  }
}

class _FailedFirstLoad extends StatelessWidget {
  const _FailedFirstLoad({required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final offline = controller.offline.value;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: AppSpacing.s16),
        StateView(
          icon: offline ? Icons.wifi_off_rounded : Icons.error_outline,
          title: offline ? l10n.splashOfflineTitle : l10n.homeLoadErrorNoCache,
          body: offline ? l10n.loginErrorOffline : null,
          actions: [
            PrimaryButton(
              label: l10n.retry,
              onPressed: () => unawaited(controller.refreshHome()),
            ),
          ],
        ),
      ],
    );
  }
}

/// «تواصل مع مركز المراقبة»: the number and a call button.
Future<void> showMonitoringSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    builder: (context) {
      final l10n = AppLocalizations.of(context);
      const phone = AppConfig.monitoringPhone;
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
              Text(
                l10n.monitoringCenter,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.s3),
              if (phone.isEmpty)
                Text(l10n.noMonitoringPhone)
              else ...[
                Text(
                  phone,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppFonts.mono,
                    fontFamilyFallback: AppFonts.monoFallback,
                    fontSize: AppTextSize.t3xl,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: AppSpacing.s4),
                PrimaryButton(
                  icon: Icons.phone,
                  label: l10n.callMonitoring,
                  onPressed: () => unawaited(callMonitoringCentre()),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}
