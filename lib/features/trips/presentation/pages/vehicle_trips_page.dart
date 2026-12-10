import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/app_routes.dart';
import '../../../../core/state/view_status.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../alerts/presentation/widgets/alert_format.dart';
import '../../../fleet/presentation/controllers/fleet_controller.dart';
import '../../../home/presentation/home_format.dart';
import '../../domain/entities/trip.dart';
import '../controllers/vehicle_trips_controller.dart';

class VehicleTripsBinding extends Bindings {
  @override
  void dependencies() =>
      Get.lazyPut<VehicleTripsController>(VehicleTripsController.new);
}

/// «4:38» for minutes; under an hour «46 د».
String durationText(AppLocalizations l10n, double minutes) {
  final total = minutes.round();
  if (total < 60) {
    return l10n.minutesValue(total);
  }
  return '${total ~/ 60}:${(total % 60).toString().padLeft(2, '0')}';
}

String _hoursMinutes(double minutes) {
  final total = minutes.round();
  return '${total ~/ 60}:${(total % 60).toString().padLeft(2, '0')}';
}

/// M12: one vehicle's completed trips in a period, with the period's summary; a trip opens its route.
///
/// Trip rows show times, not places: the report and the trip service give coordinates only, no place names
/// (docs/QUESTIONS.md).
class VehicleTripsPage extends GetView<VehicleTripsController> {
  const VehicleTripsPage({super.key});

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
            Text(l10n.tripsTitle),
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
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (offline && controller.lastSync.value != null)
              StatusStrip(
                text: l10n.offlineBanner(clockTime(controller.lastSync.value!)),
              ),
            Padding(
              padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
              child: _PeriodBar(controller: controller, enabled: !offline),
            ),
            if (status == ViewStatus.refreshing)
              const LinearProgressIndicator(minHeight: 2),
            Expanded(
              child: RefreshIndicator(
                onRefresh: controller.load,
                child: switch (status) {
                  ViewStatus.loading || ViewStatus.idle
                      when controller.trips.isEmpty =>
                    const _Skeleton(),
                  ViewStatus.error when controller.trips.isEmpty => _Centered(
                    child: StateView(
                      icon: offline
                          ? Icons.wifi_off_rounded
                          : Icons.error_outline,
                      title: offline
                          ? l10n.splashOfflineTitle
                          : l10n.tripsLoadError,
                      actions: [
                        OutlinedButton(
                          onPressed: () => unawaited(controller.load()),
                          child: Text(l10n.retry),
                        ),
                      ],
                    ),
                  ),
                  _ => _TripList(controller: controller),
                },
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _PeriodBar extends StatelessWidget {
  const _PeriodBar({required this.controller, required this.enabled});

  final VehicleTripsController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final entries = [
      (TripPeriod.today, l10n.periodToday),
      (TripPeriod.yesterday, l10n.periodYesterday),
      (TripPeriod.week, l10n.periodWeek),
      (TripPeriod.custom, l10n.periodCustom),
    ];
    return Row(
      children: [
        for (final (period, label) in entries) ...[
          Expanded(
            child: _PeriodButton(
              key: Key('trips.period.${period.name}'),
              label: label,
              selected: controller.period.value == period,
              onTap: !enabled
                  ? null
                  : () async {
                      if (period != TripPeriod.custom) {
                        await controller.selectPeriod(period);
                        return;
                      }
                      final now = DateTime.now();
                      final range = await showDateRangePicker(
                        context: context,
                        firstDate: now.subtract(const Duration(days: 365)),
                        lastDate: now,
                        initialDateRange: controller.customRange.value,
                      );
                      if (range == null) {
                        return;
                      }
                      final days = range.end.difference(range.start).inDays;
                      final limited =
                          days >= VehicleTripsController.maxCustomDays
                          ? DateTimeRange(
                              start: range.end.subtract(
                                const Duration(
                                  days:
                                      VehicleTripsController.maxCustomDays - 1,
                                ),
                              ),
                              end: range.end,
                            )
                          : range;
                      await controller.selectPeriod(
                        TripPeriod.custom,
                        range: limited,
                      );
                    },
            ),
          ),
          if (period != TripPeriod.custom) const SizedBox(width: AppSpacing.s2),
        ],
      ],
    );
  }
}

class _PeriodButton extends StatelessWidget {
  const _PeriodButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.text : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.r2xl),
          side: BorderSide(color: selected ? AppColors.text : AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                color: selected
                    ? AppColors.surface
                    : (onTap == null ? AppColors.textDisabled : AppColors.text),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TripList extends StatelessWidget {
  const _TripList({required this.controller});

  final VehicleTripsController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final groups = controller.byDay;
    final multiDay =
        controller.period.value == TripPeriod.week ||
        controller.period.value == TripPeriod.custom;
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.extentAfter < 300) {
          unawaited(controller.loadMore());
        }
        return false;
      },
      child: ListView(
        key: const Key('trips.list'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.s4,
          0,
          AppSpacing.s4,
          AppSpacing.s6,
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: _Summary(
                  label: l10n.summaryTrips,
                  value: '${controller.totalTrips.value}',
                ),
              ),
              const SizedBox(width: AppSpacing.s2),
              Expanded(
                child: _Summary(
                  label: l10n.summaryDistance,
                  value: l10n.distanceValue(
                    controller.distanceKm.round().toString(),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s2),
              Expanded(
                child: _Summary(
                  label: l10n.summaryDriving,
                  value: _hoursMinutes(controller.drivingMinutes),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s3),
          if (controller.trips.isEmpty)
            Padding(
              padding: const EdgeInsetsDirectional.only(top: AppSpacing.s10),
              child: StateView(
                icon: Icons.route_outlined,
                title: l10n.tripsEmpty,
              ),
            ),
          for (final MapEntry(key: day, value: trips) in groups) ...[
            if (multiDay && day.isNotEmpty)
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  vertical: AppSpacing.s2,
                ),
                child: Text(
                  dayLabel(l10n, DateTime.parse(day), DateTime.now()),
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            for (final trip in trips) ...[
              TripCard(trip: trip),
              const SizedBox(height: AppSpacing.s3),
            ],
          ],
          if (controller.loadingMore.value)
            const SkeletonBox(height: 100, radius: AppRadius.r3xl),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s3),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r2xl),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: AppTextSize.tsm,
            ),
          ),
          const SizedBox(height: AppSpacing.s1),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: AppTextSize.txl,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// One trip: start and end times, distance · duration · max speed.
class TripCard extends StatelessWidget {
  const TripCard({super.key, required this.trip});

  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final start = trip.startTime;
    final end = trip.endTime;
    final facts = [
      if (trip.distanceKm != null)
        l10n.distanceValue(trip.distanceKm!.toStringAsFixed(1)),
      if (trip.durationMinutes != null)
        durationText(l10n, trip.durationMinutes!),
      if (trip.maxSpeedKmh != null)
        l10n.speedValue(trip.maxSpeedKmh!.round().toString()),
    ].join(' · ');
    Widget line(Color dot, BoxShape shape, String label, DateTime? at) {
      return Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: dot,
              shape: shape,
              borderRadius: shape == BoxShape.rectangle
                  ? BorderRadius.circular(2)
                  : null,
            ),
          ),
          const SizedBox(width: AppSpacing.s2),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Text(
            at == null ? l10n.noValue : clockTime(at),
            style: TextStyle(
              fontFamily: AppFonts.mono,
              fontFamilyFallback: AppFonts.monoFallback,
              color: AppColors.textMuted,
            ),
          ),
        ],
      );
    }

    return Material(
      key: Key('trip-${trip.id}'),
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.r3xl),
        side: BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: () => Get.toNamed<void>(AppRoutes.tripRoute, arguments: trip),
        child: Padding(
          padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              line(
                VehicleStatusColors.moving.solid,
                BoxShape.circle,
                l10n.tripStart,
                start,
              ),
              const SizedBox(height: AppSpacing.s2),
              line(AppColors.text, BoxShape.rectangle, l10n.tripEnd, end),
              if (facts.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.s2),
                Text(
                  facts,
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontFamily: AppFonts.mono,
                    fontFamilyFallback: AppFonts.monoFallback,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Centered extends StatelessWidget {
  const _Centered({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: AppSpacing.s12),
        child,
      ],
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('trips.skeleton'),
      padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpacing.s4),
      children: [
        const Row(
          children: [
            Expanded(child: SkeletonBox(height: 72, radius: AppRadius.r2xl)),
            SizedBox(width: AppSpacing.s2),
            Expanded(child: SkeletonBox(height: 72, radius: AppRadius.r2xl)),
            SizedBox(width: AppSpacing.s2),
            Expanded(child: SkeletonBox(height: 72, radius: AppRadius.r2xl)),
          ],
        ),
        for (var i = 0; i < 5; i++) ...[
          const SizedBox(height: AppSpacing.s3),
          const SkeletonBox(height: 100, radius: AppRadius.r3xl),
        ],
      ],
    );
  }
}
