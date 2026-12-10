import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/map/map_view.dart';
import '../../../../core/state/view_status.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../alerts/presentation/widgets/alert_format.dart';
import '../../../home/presentation/home_format.dart';
import '../../domain/entities/trip.dart';
import '../controllers/trip_route_controller.dart';
import 'vehicle_trips_page.dart';

class TripRouteBinding extends Bindings {
  @override
  void dependencies() =>
      Get.lazyPut<TripRouteController>(TripRouteController.new);
}

/// M13: one trip's route on the map with start (A), end (B) and stops (P), coloured by speed, with a summary and a
/// simple playback bar.
class TripRoutePage extends GetView<TripRouteController> {
  const TripRoutePage({super.key});

  static Color colorOf(SegmentKind kind) => switch (kind) {
    SegmentKind.slow => const Color(0xFF6FB3C8),
    SegmentKind.normal => AppColors.primary,
    SegmentKind.fast => FeedbackColors.danger.solid,
    SegmentKind.gap => AppColors.textDisabled,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: Obx(() {
        final status = controller.status.value;
        final points = controller.points;
        if (status == ViewStatus.loading || status == ViewStatus.idle) {
          return const _Loading();
        }
        if (status == ViewStatus.error) {
          return _Failure(controller: controller);
        }
        return Stack(
          children: [
            Positioned.fill(child: _RouteMap(controller: controller)),
            SafeArea(
              child: Padding(
                padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
                child: _Header(trip: controller.trip),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: points.isEmpty
                  ? _Sheet(
                      child: StateView(
                        icon: Icons.route_outlined,
                        title: l10n.routeNoPoints,
                      ),
                    )
                  : _Sheet(child: _Playback(controller: controller)),
            ),
          ],
        );
      }),
    );
  }
}

class _RouteMap extends StatelessWidget {
  const _RouteMap({required this.controller});

  final TripRouteController controller;

  @override
  Widget build(BuildContext context) {
    final points = controller.points;
    final coordinates = [
      for (final p in points) LatLng(p.latitude, p.longitude),
    ];
    final centre = coordinates.isEmpty
        ? const LatLng(
            AppConfig.mapDefaultLatitude,
            AppConfig.mapDefaultLongitude,
          )
        : coordinates[coordinates.length ~/ 2];
    return MapView(
      initialCenter: centre,
      initialZoom: 13,
      onReady: null,
      layers: [
        if (coordinates.length > 1) _FitOnce(coordinates: coordinates),
        PolylineLayer(
          polylines: [
            for (final segment in controller.segments)
              Polyline(
                points: [
                  for (final p in segment.points)
                    LatLng(p.latitude, p.longitude),
                ],
                strokeWidth: 5,
                color: TripRoutePage.colorOf(segment.kind),
                pattern: segment.kind == SegmentKind.gap
                    ? StrokePattern.dashed(segments: const [10, 8])
                    : const StrokePattern.solid(),
              ),
          ],
        ),
        Obx(() {
          final current = controller.currentPoint;
          return MarkerLayer(
            markers: [
              for (final stop in controller.stops)
                Marker(
                  point: LatLng(stop.latitude!, stop.longitude!),
                  width: 30,
                  height: 30,
                  child: const _Letter('P', box: true),
                ),
              if (coordinates.isNotEmpty)
                Marker(
                  point: coordinates.first,
                  width: 34,
                  height: 34,
                  child: _Letter('A', color: VehicleStatusColors.moving.solid),
                ),
              if (coordinates.length > 1)
                Marker(
                  point: coordinates.last,
                  width: 34,
                  height: 34,
                  child: _Letter('B', color: AppColors.text),
                ),
              if (current != null)
                Marker(
                  key: const Key('route.cursor'),
                  point: LatLng(current.latitude, current.longitude),
                  width: 50,
                  height: 50,
                  child: _Cursor(heading: current.headingDegrees),
                ),
            ],
          );
        }),
      ],
    );
  }
}

/// Frames the whole route once, when the map is first laid out.
class _FitOnce extends StatefulWidget {
  const _FitOnce({required this.coordinates});

  final List<LatLng> coordinates;

  @override
  State<_FitOnce> createState() => _FitOnceState();
}

class _FitOnceState extends State<_FitOnce> {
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
              padding: const EdgeInsets.fromLTRB(40, 120, 40, 280),
              maxZoom: 16,
            ),
          );
        } on Object {
          // Not laid out: the route stays centred on its middle point.
        }
      });
    }
    return const SizedBox.shrink();
  }
}

class _Letter extends StatelessWidget {
  const _Letter(this.letter, {this.color, this.box = false});

  final String letter;
  final Color? color;
  final bool box;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: box ? AppColors.surface : color,
        shape: box ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: box ? BorderRadius.circular(AppRadius.rsm) : null,
        border: Border.all(
          color: box ? VehicleStatusColors.stopped.solid : Colors.white,
          width: 2,
        ),
      ),
      child: Text(
        letter,
        style: TextStyle(
          color: box ? VehicleStatusColors.stopped.solid : Colors.white,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _Cursor extends StatelessWidget {
  const _Cursor({this.heading});

  final double? heading;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.primary.withValues(alpha: 0.25),
      ),
      padding: const EdgeInsets.all(5),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
        ),
        child: Transform.rotate(
          angle: (heading ?? 0) * math.pi / 180,
          child: const Icon(Icons.navigation, size: 16, color: Colors.white),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.trip});

  final Trip? trip;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final start = trip?.startTime;
    final end = trip?.endTime;
    final subtitle = [
      ?trip?.vehiclePlate,
      if (start != null) dayLabel(l10n, start, DateTime.now()),
      if (start != null && end != null) '${clockTime(start)}–${clockTime(end)}',
    ].join(' · ');
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Material(
          color: AppColors.surface,
          elevation: 2,
          borderRadius: BorderRadius.circular(AppRadius.r2xl),
          child: IconButton(
            tooltip: l10n.back,
            icon: const BackButtonIcon(),
            onPressed: Get.back<void>,
          ),
        ),
        const SizedBox(width: AppSpacing.s2),
        Expanded(
          child: Material(
            color: AppColors.surface,
            elevation: 2,
            borderRadius: BorderRadius.circular(AppRadius.r2xl),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.s4,
                vertical: AppSpacing.s2,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.routeTitle(trip?.tripNumber ?? trip?.id ?? ''),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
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
        ),
      ],
    );
  }
}

class _Sheet extends StatelessWidget {
  const _Sheet({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.rsheet),
        ),
        boxShadow: [BoxShadow(color: Color(0x22000000), blurRadius: 12)],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
          child: child,
        ),
      ),
    );
  }
}

class _Playback extends StatelessWidget {
  const _Playback({required this.controller});

  final TripRouteController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final trip = controller.trip;
    final maxSpeed = controller.maxSpeedKmh;
    final fast = maxSpeed != null && maxSpeed > controller.speedLimitKmh;
    return Obx(() {
      final current = controller.currentPoint;
      final at = controller.currentTime;
      final start = controller.startAt;
      final end = controller.endAt;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (controller.playback.value?.truncated == true ||
              controller.failure.value != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(bottom: AppSpacing.s2),
              child: Text(
                controller.failure.value != null
                    ? l10n.offlineBannerNoTime
                    : l10n.routeSimplified,
                style: TextStyle(color: AppColors.textMuted),
              ),
            ),
          Row(
            children: [
              _Fact(
                l10n.routeDistance,
                trip?.distanceKm == null
                    ? l10n.noValue
                    : l10n.distanceValue(trip!.distanceKm!.toStringAsFixed(1)),
              ),
              const SizedBox(width: AppSpacing.s2),
              _Fact(
                l10n.routeDuration,
                trip?.durationMinutes == null
                    ? l10n.noValue
                    : durationText(l10n, trip!.durationMinutes!),
              ),
              const SizedBox(width: AppSpacing.s2),
              _Fact(
                l10n.routeMaxSpeed,
                maxSpeed == null ? l10n.noValue : '${maxSpeed.round()}',
                color: fast ? FeedbackColors.danger.solid : null,
              ),
              const SizedBox(width: AppSpacing.s2),
              _Fact(l10n.routeStops, '${controller.stopCount}'),
            ],
          ),
          const SizedBox(height: AppSpacing.s3),
          Row(
            children: [
              SizedBox.square(
                dimension: 56,
                child: FilledButton(
                  key: const Key('route.play'),
                  style: FilledButton.styleFrom(
                    padding: EdgeInsets.zero,
                    shape: const CircleBorder(),
                    minimumSize: const Size.square(56),
                  ),
                  onPressed: controller.togglePlay,
                  child: Icon(
                    controller.playing.value ? Icons.pause : Icons.play_arrow,
                    semanticLabel: controller.playing.value
                        ? l10n.pauseLabel
                        : l10n.playLabel,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    Slider(
                      key: const Key('route.slider'),
                      value: controller.progress.value,
                      onChanged: controller.seek,
                    ),
                    Padding(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: AppSpacing.s3,
                      ),
                      child: Row(
                        children: [
                          Text(
                            start == null ? '' : clockTime(start),
                            style: TextStyle(
                              fontFamily: AppFonts.mono,
                              fontFamilyFallback: AppFonts.monoFallback,
                              fontSize: AppTextSize.txs,
                              color: AppColors.textMuted,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              [
                                if (at != null) clockTime(at),
                                if (current?.speedKmh != null)
                                  l10n.speedValue(
                                    current!.speedKmh!.round().toString(),
                                  ),
                              ].join(' · '),
                              key: const Key('route.current'),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: AppTextSize.tsm,
                              ),
                            ),
                          ),
                          Text(
                            end == null ? '' : clockTime(end),
                            style: TextStyle(
                              fontFamily: AppFonts.mono,
                              fontFamilyFallback: AppFonts.monoFallback,
                              fontSize: AppTextSize.txs,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton(
                key: const Key('route.speed'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(56, AppSizes.touchTarget),
                ),
                onPressed: controller.cycleSpeed,
                child: Semantics(
                  label: l10n.playbackSpeed(controller.speed.value),
                  child: Text('×${controller.speed.value}'),
                ),
              ),
            ],
          ),
        ],
      );
    });
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value, {this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsetsDirectional.all(AppSpacing.s2_5),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(AppRadius.rxl),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: AppTextSize.txs,
              ),
            ),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontWeight: FontWeight.w700, color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const SafeArea(
      child: Column(
        children: [
          Expanded(child: SkeletonBox(height: double.infinity, radius: 0)),
          Padding(
            padding: EdgeInsetsDirectional.all(AppSpacing.s4),
            child: SkeletonBox(height: 120, radius: AppRadius.r3xl),
          ),
        ],
      ),
    );
  }
}

class _Failure extends StatelessWidget {
  const _Failure({required this.controller});

  final TripRouteController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final offline = controller.needsConnection;
    return SafeArea(
      child: Center(
        child: StateView(
          icon: offline ? Icons.wifi_off_rounded : Icons.error_outline,
          title: offline ? l10n.routeNeedsConnection : l10n.routeLoadError,
          actions: [
            OutlinedButton(onPressed: controller.load, child: Text(l10n.retry)),
            TextButton(onPressed: Get.back<void>, child: Text(l10n.back)),
          ],
        ),
      ),
    );
  }
}
