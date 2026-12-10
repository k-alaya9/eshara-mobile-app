import 'dart:async';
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
import '../../../fleet/domain/entities/fleet_vehicle.dart';
import '../../../fleet/presentation/widgets/vehicle_widgets.dart';
import '../../../home/presentation/home_format.dart';
import '../../domain/entities/geofence.dart';
import 'vehicle_zones_controller.dart';

class VehicleZonesBinding extends Bindings {
  @override
  void dependencies() =>
      Get.lazyPut<VehicleZonesController>(VehicleZonesController.new);
}

/// The zone's own `#RRGGBB` colour, else one by category: red for forbidden zones, the brand blue for depots and
/// branches, amber for the rest.
Color zoneColor(VehicleZone zone) {
  final hex = zone.color?.replaceFirst('#', '');
  if (hex != null && hex.length == 6) {
    final value = int.tryParse(hex, radix: 16);
    if (value != null) {
      return Color(0xFF000000 | value);
    }
  }
  return switch (zone.category?.toUpperCase()) {
    'FORBIDDEN' || 'HOT' || 'BORDER' => FeedbackColors.danger.solid,
    'WAREHOUSE' || 'BRANCH' => AppColors.primary,
    _ => FeedbackColors.warning.solid,
  };
}

/// «دائرة 800 م · تنبيه عند الخروج · حرجة» (M11).
String zoneDescription(AppLocalizations l10n, VehicleZone zone) {
  final parts = <String>[
    switch (zone.geometry) {
      CircleGeometry(:final radiusMeters) => l10n.zoneCircle(
        radiusMeters >= 1000
            ? l10n.kilometres((radiusMeters / 1000).toStringAsFixed(1))
            : l10n.metres(radiusMeters.round().toString()),
      ),
      PolygonGeometry() => l10n.zonePolygon,
      UnknownGeometry() => '',
    },
    if (zone.rulesKnown) ...[
      if (zone.triggers.isEmpty)
        l10n.zoneNoRules
      else if (zone.triggers.contains(GeofenceEventType.entered) &&
          zone.triggers.contains(GeofenceEventType.exited))
        l10n.triggerBoth
      else if (zone.triggers.contains(GeofenceEventType.entered))
        l10n.triggerEntry
      else if (zone.triggers.contains(GeofenceEventType.exited))
        l10n.triggerExit,
      if (zone.triggers.contains(GeofenceEventType.stayed)) l10n.triggerStay,
      if (zone.scheduled) l10n.zoneScheduled,
    ],
    if (zone.critical) l10n.zoneCritical,
  ];
  return parts.where((p) => p.isNotEmpty).join(' · ');
}

/// The points that frame [zone] on the map (a circle by its bounding box).
List<LatLng> zoneFrame(VehicleZone zone) => switch (zone.geometry) {
  PolygonGeometry(:final vertices) => [
    for (final v in vertices) LatLng(v.latitude, v.longitude),
  ],
  CircleGeometry(:final center, :final radiusMeters) => () {
    final dLat = radiusMeters / 111320;
    final dLon =
        radiusMeters /
        (111320 * math.cos(center.latitude * math.pi / 180)).abs().clamp(
          1,
          double.infinity,
        );
    return [
      LatLng(center.latitude - dLat, center.longitude - dLon),
      LatLng(center.latitude + dLat, center.longitude + dLon),
    ];
  }(),
  UnknownGeometry() => const <LatLng>[],
};

/// M11: the zones that apply to one vehicle on a map and in a list, whether the vehicle is inside each one, and its
/// last entries and exits. Zones are created and linked on the web.
class VehicleZonesPage extends GetView<VehicleZonesController> {
  const VehicleZonesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: Obx(() {
        final vehicle = controller.vehicle;
        final zones = controller.sorted;
        return Column(
          children: [
            SizedBox(
              height: 300,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: _ZonesMap(
                      zones: zones,
                      vehicle: vehicle,
                      focused: controller.focused.value,
                      presence: controller.presenceIn,
                    ),
                  ),
                  PositionedDirectional(
                    top: MediaQuery.paddingOf(context).top + AppSpacing.s4,
                    start: AppSpacing.s4,
                    end: AppSpacing.s4,
                    child: Row(
                      children: [
                        _MapButton(
                          tooltip: l10n.back,
                          onPressed: Get.back<void>,
                          child: const BackButtonIcon(),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: AppSpacing.s3,
                            vertical: AppSpacing.s2,
                          ),
                          decoration: _floating,
                          child: Text(
                            l10n.zonesHeader(
                              vehicle?.displayName ?? l10n.linkGeofences,
                            ),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: AppTextSize.tsm,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Transform.translate(
                offset: const Offset(0, -22),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(AppRadius.rsheet),
                    ),
                  ),
                  child: _List(controller: controller, zones: zones),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

BoxDecoration get _floating => BoxDecoration(
  color: AppColors.surface,
  borderRadius: const BorderRadius.all(Radius.circular(AppRadius.rlg)),
  boxShadow: const [
    BoxShadow(color: Color(0x24000000), blurRadius: 8, offset: Offset(0, 2)),
  ],
);

class _MapButton extends StatelessWidget {
  const _MapButton({
    required this.tooltip,
    required this.onPressed,
    required this.child,
  });

  final String tooltip;
  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppSizes.touchTarget,
      height: AppSizes.touchTarget,
      decoration: _floating,
      child: IconButton(tooltip: tooltip, onPressed: onPressed, icon: child),
    );
  }
}

class _ZonesMap extends StatelessWidget {
  const _ZonesMap({
    required this.zones,
    required this.vehicle,
    required this.focused,
    required this.presence,
  });

  final List<VehicleZone> zones;
  final FleetVehicle? vehicle;
  final String? focused;
  final ZonePresence Function(VehicleZone) presence;

  @override
  Widget build(BuildContext context) {
    final point = vehicle != null && vehicle!.hasPosition
        ? LatLng(vehicle!.latitude!, vehicle!.longitude!)
        : null;
    final target = zones.where((z) => z.id == focused).firstOrNull;
    final frame = [
      ...?(target == null ? null : zoneFrame(target)),
      if (target == null) ...[
        for (final zone in zones) ...zoneFrame(zone),
        ?point,
      ],
    ];
    final centre =
        point ??
        (frame.isEmpty
            ? const LatLng(
                AppConfig.mapDefaultLatitude,
                AppConfig.mapDefaultLongitude,
              )
            : frame.first);
    final now = DateTime.now().toUtc();
    return MapView(
      initialCenter: centre,
      initialZoom: 13,
      layers: [
        if (frame.length > 1)
          _FitTo(key: ValueKey('fit-${focused ?? 'all'}'), coordinates: frame),
        PolygonLayer(
          polygons: [
            for (final zone in zones)
              if (zone.geometry case PolygonGeometry(:final vertices))
                Polygon(
                  points: [
                    for (final v in vertices) LatLng(v.latitude, v.longitude),
                  ],
                  color: zoneColor(zone).withValues(alpha: .14),
                  borderColor: zoneColor(zone),
                  borderStrokeWidth: zone.id == focused ? 3 : 2,
                ),
          ],
        ),
        CircleLayer(
          circles: [
            for (final zone in zones)
              if (zone.geometry case CircleGeometry(
                :final center,
                :final radiusMeters,
              ))
                CircleMarker(
                  point: LatLng(center.latitude, center.longitude),
                  radius: radiusMeters,
                  useRadiusInMeter: true,
                  color: zoneColor(zone).withValues(alpha: .14),
                  borderColor: zoneColor(zone),
                  borderStrokeWidth: zone.id == focused ? 3 : 2,
                ),
          ],
        ),
        if (point != null)
          ClusteredPinLayer(
            pins: [
              MapPin(
                id: 'vehicle',
                point: point,
                size: 44,
                clusterable: false,
                child: VehicleMarker(
                  status: vehicle!.statusAt(now),
                  heading: vehicle!.heading,
                  selected: true,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// Frames [coordinates] when first laid out; a new key frames again (a tapped zone).
class _FitTo extends StatefulWidget {
  const _FitTo({super.key, required this.coordinates});

  final List<LatLng> coordinates;

  @override
  State<_FitTo> createState() => _FitToState();
}

class _FitToState extends State<_FitTo> {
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
              padding: const EdgeInsets.fromLTRB(32, 80, 32, 48),
              maxZoom: 16,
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

class _List extends StatelessWidget {
  const _List({required this.controller, required this.zones});

  final VehicleZonesController controller;
  final List<VehicleZone> zones;

  @override
  Widget build(BuildContext context) => Obx(() => _content(context));

  Widget _content(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final status = controller.status.value;
    final synced = controller.lastSync.value;
    final loading =
        zones.isEmpty &&
        (status == ViewStatus.idle || status == ViewStatus.loading);
    return RefreshIndicator(
      onRefresh: controller.load,
      child: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.s4,
          AppSpacing.s4,
          AppSpacing.s4,
          AppSpacing.s8,
        ),
        children: [
          if (controller.offline.value) ...[
            StatusStrip(
              text: l10n.offlineBanner(
                synced == null ? l10n.noValue : clockTime(synced),
              ),
              warning: true,
            ),
            const SizedBox(height: AppSpacing.s3),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  l10n.linkedZones,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: AppTextSize.txl,
                  ),
                ),
              ),
              if (zones.isNotEmpty)
                Text(
                  l10n.zonesCount(zones.length),
                  key: const Key('zones.count'),
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: AppTextSize.tsm,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.s3),
          if (loading)
            for (var i = 0; i < 3; i++) ...[
              const SkeletonBox(height: 62, radius: AppRadius.r2xl),
              const SizedBox(height: AppSpacing.s2),
            ]
          else if (zones.isEmpty && status == ViewStatus.error)
            Container(
              key: const Key('zones.error'),
              padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
              decoration: BoxDecoration(
                color: FeedbackColors.danger.tint,
                borderRadius: BorderRadius.circular(AppRadius.r3xl),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.zonesError,
                    style: TextStyle(color: FeedbackColors.danger.ink),
                  ),
                  const SizedBox(height: AppSpacing.s2),
                  OutlinedButton(
                    onPressed: () => unawaited(controller.load()),
                    child: Text(l10n.retry),
                  ),
                ],
              ),
            )
          else if (zones.isEmpty)
            Container(
              key: const Key('zones.empty'),
              padding: const EdgeInsetsDirectional.all(AppSpacing.s5),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.r3xl),
                border: Border.all(color: AppColors.borderStrong),
              ),
              child: Column(
                children: [
                  Text(
                    l10n.zonesEmpty,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: AppSpacing.s2),
                  Text(
                    l10n.zonesEmptyBody,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                ],
              ),
            )
          else ...[
            for (final zone in zones) ...[
              _ZoneRow(
                zone: zone,
                presence: controller.presenceIn(zone),
                focused: controller.focused.value == zone.id,
                onTap: () => controller.focus(
                  controller.focused.value == zone.id ? null : zone.id,
                ),
              ),
              const SizedBox(height: AppSpacing.s2),
            ],
            const SizedBox(height: AppSpacing.s3),
            Text(
              l10n.recentCrossings,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: AppTextSize.tmd,
              ),
            ),
            const SizedBox(height: AppSpacing.s2),
            _Crossings(controller: controller),
          ],
        ],
      ),
    );
  }
}

class _ZoneRow extends StatelessWidget {
  const _ZoneRow({
    required this.zone,
    required this.presence,
    required this.focused,
    required this.onTap,
  });

  final VehicleZone zone;
  final ZonePresence presence;
  final bool focused;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final badge = switch (presence) {
      ZonePresence.inside => (l10n.zoneInside, FeedbackColors.success),
      ZonePresence.outside => (l10n.zoneOutside, FeedbackColors.neutral),
      ZonePresence.unknown => (l10n.zoneUnknown, FeedbackColors.neutral),
    };
    return Material(
      key: Key('zones.row.${zone.id}'),
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.r2xl),
        side: BorderSide(
          color: focused ? zoneColor(zone) : AppColors.border,
          width: focused ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.s3_5,
            vertical: AppSpacing.s3,
          ),
          child: Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: zoneColor(zone),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: AppSpacing.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      zone.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: AppTextSize.tmd,
                      ),
                    ),
                    Text(
                      zoneDescription(l10n, zone),
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: AppTextSize.tsm,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s2),
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacing.s2,
                  vertical: AppSpacing.s1,
                ),
                decoration: BoxDecoration(
                  color: badge.$2.tint,
                  borderRadius: BorderRadius.circular(AppRadius.rfull),
                ),
                child: Text(
                  badge.$1,
                  style: TextStyle(
                    color: badge.$2.ink,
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

class _Crossings extends StatelessWidget {
  const _Crossings({required this.controller});

  final VehicleZonesController controller;

  @override
  Widget build(BuildContext context) => Obx(() => _content(context));

  Widget _content(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final events = controller.events;
    if (events.isEmpty) {
      return Text(
        l10n.noCrossings,
        key: const Key('zones.noCrossings'),
        style: TextStyle(color: AppColors.textMuted),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r2xl),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (final (index, event) in events.indexed) ...[
            if (index > 0) Divider(height: 1, color: AppColors.divider),
            _CrossingRow(
              event: event,
              name: controller.nameOf(event.geofenceId),
            ),
          ],
        ],
      ),
    );
  }
}

class _CrossingRow extends StatelessWidget {
  const _CrossingRow({required this.event, required this.name});

  final GeofenceEvent event;
  final String name;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final zone = name.isEmpty ? l10n.unknownZoneName : name;
    final entered = event.eventType == GeofenceEventType.entered;
    final colors = entered ? FeedbackColors.success : FeedbackColors.warning;
    final at = event.occurredAt;
    return Padding(
      key: Key('zones.event.${event.id}'),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.s3_5,
        vertical: AppSpacing.s2_5,
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: colors.tint,
              borderRadius: BorderRadius.circular(AppRadius.rmd),
            ),
            child: Icon(
              entered ? Icons.login : Icons.logout,
              size: 16,
              color: colors.ink,
            ),
          ),
          const SizedBox(width: AppSpacing.s2_5),
          Expanded(
            child: Text(switch (event.eventType) {
              GeofenceEventType.entered => l10n.enteredZone(zone),
              GeofenceEventType.exited => l10n.exitedZone(zone),
              _ => l10n.stayedZone(zone),
            }),
          ),
          if (at != null)
            Text(
              alertTime(l10n, at),
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: AppTextSize.txs,
              ),
            ),
        ],
      ),
    );
  }
}
