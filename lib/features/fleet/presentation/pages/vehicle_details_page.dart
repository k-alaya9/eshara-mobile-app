import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:latlong2/latlong.dart';

import '../../../../app/app_routes.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/connectivity/connectivity_service.dart';
import '../../../../core/map/map_view.dart';
import '../../../../core/security/permissions.dart';
import '../../../../core/state/view_status.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../home/presentation/home_format.dart';
import '../../../home/presentation/home_page.dart';
import '../../../incidents/domain/entities/incident.dart';
import '../../../incidents/presentation/customer/incident_pages.dart';
import '../../../theft/domain/theft.dart';
import '../../../theft/presentation/theft_pages.dart';
import '../../../shell/presentation/shell_page.dart';
import '../../../tracking/domain/entities/vehicle_location.dart';
import '../../domain/entities/fleet_vehicle.dart';
import '../../domain/entities/vehicle.dart';
import '../controllers/fleet_controller.dart';
import '../controllers/vehicle_details_controller.dart';
import '../widgets/vehicle_widgets.dart';

class VehicleDetailsBinding extends Bindings {
  @override
  void dependencies() =>
      Get.lazyPut<VehicleDetailsController>(VehicleDetailsController.new);
}

/// M10: the vehicle's last position and readings, driver, device, open incident and links.
///
/// Battery, GSM and supply voltage are shown when the tracking service has them from the device; GPS quality comes from the tracking service's
/// satellites and fix validity when it sends them. The sensitive actions (theft mode S04/M19, the vehicle's commands
/// M20 with S06) follow what the server allows this user.
class VehicleDetailsPage extends GetView<VehicleDetailsController> {
  const VehicleDetailsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final fleet = Get.isRegistered<FleetController>()
        ? Get.find<FleetController>()
        : null;
    final online = Get.isRegistered<ConnectivityService>()
        ? Get.find<ConnectivityService>().online
        : true.obs;
    return Scaffold(
      body: Obx(() {
        final loaded = controller.vehicle.value;
        final status = controller.status.value;
        if (loaded == null) {
          return SafeArea(
            child: status == ViewStatus.error
                ? Center(
                    child: StateView(
                      icon: Icons.error_outline,
                      title: l10n.detailsLoadError,
                      actions: [
                        PrimaryButton(
                          label: l10n.retry,
                          onPressed: () => unawaited(
                            controller.loadVehicleDetails(
                              controller.vehicleId ?? '',
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : const _DetailsSkeleton(),
          );
        }
        final now = fleet?.now.value ?? DateTime.now().toUtc();
        final view = _merge(
          fleet?.vehicle(loaded.id) ?? FleetVehicle.fromVehicle(loaded),
          controller.livePosition.value,
          controller.latestFix.value,
        );
        return _Content(
          vehicle: loaded,
          view: view,
          fix: controller.latestFix.value,
          driver: controller.driver.value?.driverName ?? loaded.driverName,
          incident: controller.openIncident.value,
          theft: controller.theft.value,
          onTheftChanged: controller.loadTheft,
          now: now,
          offline: !online.value,
        );
      }),
    );
  }

  /// The vehicle with the newest of the fleet's, the live link's and the tracking service's positions.
  static FleetVehicle _merge(
    FleetVehicle base,
    VehicleLocation? live,
    VehicleLocation? latest,
  ) {
    var view = base;
    for (final position in [latest, live]) {
      if (position == null) {
        continue;
      }
      final at = position.recordedAt;
      final held = view.lastFixAt;
      if (held != null && (at == null || !at.isAfter(held))) {
        continue;
      }
      view = FleetVehicle(
        id: view.id,
        plate: view.plate,
        name: view.name,
        driverId: view.driverId,
        driverName: view.driverName,
        groupName: view.groupName,
        fleetName: view.fleetName,
        lifecycleRaw: view.lifecycleRaw,
        trackingRaw: position.statusRaw ?? view.trackingRaw,
        latitude: position.latitude,
        longitude: position.longitude,
        speedKmh: position.speedKmh ?? view.speedKmh,
        heading: position.headingDegrees ?? view.heading,
        ignition: position.ignition ?? view.ignition,
        lastFixAt: at,
        deviceId: view.deviceId,
        odometerKm: view.odometerKm,
        live: position.source == LocationSource.live,
      );
    }
    return view;
  }
}

class _Content extends StatelessWidget {
  const _Content({
    required this.vehicle,
    required this.view,
    required this.fix,
    required this.driver,
    required this.incident,
    required this.theft,
    required this.onTheftChanged,
    required this.now,
    required this.offline,
  });

  final Vehicle vehicle;
  final FleetVehicle view;
  final VehicleLocation? fix;
  final String? driver;
  final Incident? incident;
  final TheftState? theft;
  final Future<void> Function() onTheftChanged;
  final DateTime now;
  final bool offline;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final status = view.statusAt(now);
    final isOffline = status == VehicleLiveStatus.offline;
    final lastFix = view.lastFixAt;
    final ago = lastFix == null ? l10n.noValue : agoShort(l10n, lastFix, now);
    final odometer = fix?.odometerKm ?? view.odometerKm;
    final subtitle = [
      ?view.fleetName,
      if (view.groupName != view.fleetName) ?view.groupName,
    ].join(' · ');
    final gps = _gpsText(l10n, fix);
    final readings = <Widget>[
      MetricTile(
        icon: Icons.speed,
        label: l10n.speedLabel,
        value: speedText(l10n, view, now),
      ),
      MetricTile(
        icon: Icons.key_outlined,
        label: l10n.ignitionLabel,
        value: isOffline || view.ignition == null
            ? l10n.noValue
            : view.ignition!
            ? l10n.ignitionOn
            : l10n.ignitionOff,
        valueColor: !isOffline && view.ignition == true
            ? VehicleStatusColors.moving.ink
            : null,
      ),
      MetricTile(icon: Icons.schedule, label: l10n.lastSeenLabel, value: ago),
      if (gps != null)
        MetricTile(
          icon: Icons.signal_cellular_alt,
          label: l10n.gpsLabel,
          value: gps,
        ),
      if (fix?.batteryPercent != null)
        MetricTile(
          icon: Icons.battery_std_outlined,
          label: l10n.deviceBatteryLabel,
          value: l10n.percentValue(fix!.batteryPercent!),
        ),
      if (fix?.gsmPercent != null)
        MetricTile(
          icon: Icons.network_cell,
          label: l10n.gsmLabel,
          value: l10n.percentValue(fix!.gsmPercent!),
        ),
      if (fix?.externalVoltage != null)
        MetricTile(
          icon: Icons.bolt_outlined,
          label: l10n.supplyVoltageLabel,
          value: l10n.voltValue(fix!.externalVoltage!.toStringAsFixed(1)),
        ),
      if (odometer != null)
        MetricTile(
          icon: Icons.route_outlined,
          label: l10n.odometerLabel,
          value: l10n.odometerValue(
            NumberFormat.decimalPattern('en').format(odometer.round()),
          ),
        ),
    ];
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _HeaderMap(view: view, status: status),
        if (offline)
          StatusStrip(text: l10n.offlineBannerNoTime)
        else if (isOffline)
          StatusStrip(warning: true, text: l10n.vehicleOfflineNotice(ago)),
        Padding(
          padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      view.displayName,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  VehicleStatusBadge(status: status),
                ],
              ),
              const SizedBox(height: AppSpacing.s2),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSpacing.s2,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadius.rmd),
                      border: Border.all(color: AppColors.text),
                    ),
                    child: Text(
                      view.plate,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        fontFamily: AppFonts.mono,
                        fontFamilyFallback: AppFonts.monoFallback,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(width: AppSpacing.s2),
                    Flexible(
                      child: Text(
                        subtitle,
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    ),
                  ],
                ],
              ),
              if (status == VehicleLiveStatus.stolen) ...[
                const SizedBox(height: AppSpacing.s3),
                InlineMessage(text: l10n.theftActive),
              ],
              const SizedBox(height: AppSpacing.s4),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: AppSpacing.s3,
                crossAxisSpacing: AppSpacing.s3,
                childAspectRatio: 2.3,
                children: readings,
              ),
              const SizedBox(height: AppSpacing.s4),
              _PeopleAndDevice(
                driver: driver,
                deviceId: view.deviceId,
                deviceOnline: !isOffline,
              ),
              const SizedBox(height: AppSpacing.s4),
              GestureDetector(
                onTap: incident == null ? null : () => openIncident(incident!),
                child: _IncidentCard(incident: incident),
              ),
              const SizedBox(height: AppSpacing.s4),
              _Links(vehicleId: view.id),
              if ((theft != null && (theft!.isActive || theft!.canActivate)) ||
                  _canSeeCommands) ...[
                const SizedBox(height: AppSpacing.s4),
                _SensitiveActions(
                  theft:
                      theft != null && (theft!.isActive || theft!.canActivate)
                      ? theft
                      : null,
                  vehicleId: view.id,
                  commands: _canSeeCommands,
                  plate: view.plate,
                  offline: offline,
                  onChanged: onTheftChanged,
                ),
              ],
              const SizedBox(height: AppSpacing.s8),
            ],
          ),
        ),
      ],
    );
  }

  /// «قوية · 9 قمر» from the tracking service's fix. Null when it said nothing about satellites or validity.
  static String? _gpsText(AppLocalizations l10n, VehicleLocation? fix) {
    final satellites = fix?.satellites;
    final valid = fix?.gpsValid;
    if (satellites == null && valid == null) {
      return null;
    }
    final quality = valid == false || satellites == 0
        ? l10n.gpsNone
        : (satellites ?? 0) < 5
        ? l10n.gpsWeak
        : l10n.gpsStrong;
    return satellites == null
        ? quality
        : l10n.gpsSatellites(quality, satellites);
  }
}

class _HeaderMap extends StatelessWidget {
  const _HeaderMap({required this.view, required this.status});

  final FleetVehicle view;
  final VehicleLiveStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final point = view.hasPosition
        ? LatLng(view.latitude!, view.longitude!)
        : const LatLng(
            AppConfig.mapDefaultLatitude,
            AppConfig.mapDefaultLongitude,
          );
    return SizedBox(
      height: 240,
      child: Stack(
        children: [
          Positioned.fill(
            child: MapView(
              key: ValueKey('details-map-${view.latitude}-${view.longitude}'),
              initialCenter: point,
              initialZoom: view.hasPosition ? 15 : 11,
              layers: [
                if (view.hasPosition)
                  ClusteredPinLayer(
                    pins: [
                      MapPin(
                        id: view.id,
                        point: point,
                        size: 56,
                        clusterable: false,
                        child: VehicleMarker(
                          status: status,
                          heading: view.heading,
                          selected: true,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          PositionedDirectional(
            top: MediaQuery.paddingOf(context).top + AppSpacing.s3,
            start: AppSpacing.s4,
            child: _MapButton(
              tooltip: l10n.back,
              icon: const BackButtonIcon(),
              onPressed: Get.back<void>,
            ),
          ),
          PositionedDirectional(
            top: MediaQuery.paddingOf(context).top + AppSpacing.s3,
            end: AppSpacing.s4,
            child: _MapButton(
              key: const Key('details.follow'),
              tooltip: l10n.followButton,
              icon: Icon(Icons.my_location, color: AppColors.primary),
              label: l10n.followButton,
              onPressed: () {
                Get.back<void>();
                if (Get.isRegistered<ShellController>()) {
                  Get.find<ShellController>().select(1);
                }
                if (Get.isRegistered<FleetController>()) {
                  Get.find<FleetController>().follow(view.id);
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MapButton extends StatelessWidget {
  const _MapButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.label,
  });

  final String tooltip;
  final Widget icon;
  final String? label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      elevation: 2,
      borderRadius: BorderRadius.circular(AppRadius.r2xl),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.r2xl),
        onTap: onPressed,
        child: Tooltip(
          message: tooltip,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppSizes.touchTarget + 8,
              minHeight: AppSizes.touchTarget + 8,
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.s3,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  icon,
                  if (label != null) ...[
                    const SizedBox(width: AppSpacing.s1_5),
                    Text(
                      label!,
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PeopleAndDevice extends StatelessWidget {
  const _PeopleAndDevice({
    required this.driver,
    required this.deviceId,
    required this.deviceOnline,
  });

  final String? driver;
  final String? deviceId;
  final bool deviceOnline;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final id = deviceId;
    // Never the full IMEI on the phone (M10 rule 4): its last five digits only.
    final shortId = id == null
        ? null
        : '…${id.length > 5 ? id.substring(id.length - 5) : id}';
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r3xl),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundColor: AppColors.primaryTint,
              child: Text(
                initialsOf(driver),
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            title: Text(
              l10n.driverLabel,
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: AppTextSize.tsm,
              ),
            ),
            subtitle: Text(
              driver ?? l10n.unassignedDriver,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.text,
                fontSize: AppTextSize.tlg,
              ),
            ),
          ),
          Divider(height: 1, color: AppColors.divider),
          ListTile(
            leading: CircleAvatar(
              backgroundColor: AppColors.surfaceMuted,
              child: Icon(Icons.memory, color: AppColors.textSecondary),
            ),
            title: Text(
              l10n.deviceLabel,
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: AppTextSize.tsm,
              ),
            ),
            subtitle: Text(
              shortId ?? l10n.noDevice,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.start,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.text,
                fontFamily: AppFonts.mono,
                fontFamilyFallback: AppFonts.monoFallback,
              ),
            ),
            trailing: shortId == null
                ? null
                : Text(
                    deviceOnline ? l10n.deviceOnline : l10n.deviceOffline,
                    style: TextStyle(
                      color: deviceOnline
                          ? VehicleStatusColors.moving.ink
                          : AppColors.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _IncidentCard extends StatelessWidget {
  const _IncidentCard({required this.incident});

  final Incident? incident;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final open = incident;
    if (open == null) {
      return Container(
        padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.r3xl),
          border: Border.all(color: AppColors.borderStrong),
        ),
        child: Row(
          children: [
            Icon(
              Icons.verified_user_outlined,
              color: VehicleStatusColors.moving.solid,
            ),
            const SizedBox(width: AppSpacing.s3),
            Expanded(child: Text(l10n.noOpenIncident)),
          ],
        ),
      );
    }
    final theft = open.incidentType.toUpperCase().contains('THEFT');
    return Container(
      key: const Key('details.incident'),
      padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
      decoration: BoxDecoration(
        color: FeedbackColors.danger.tint,
        borderRadius: BorderRadius.circular(AppRadius.r3xl),
        border: Border.all(color: FeedbackColors.danger.solid),
      ),
      child: Row(
        children: [
          Icon(Icons.shield_outlined, color: FeedbackColors.danger.ink),
          const SizedBox(width: AppSpacing.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  theft
                      ? l10n.theftActive
                      : (open.typeName ?? l10n.incidentOpen),
                  style: TextStyle(
                    color: FeedbackColors.danger.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  l10n.incidentStatusLine(
                    incidentStatusLabel(l10n, open.statusRaw),
                  ),
                  style: TextStyle(color: FeedbackColors.danger.ink),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The commands screen (M20) is offered to a user with `COMMAND_READ`; the server still checks every call.
bool get _canSeeCommands =>
    Get.isRegistered<AuthController>() &&
    Get.find<AuthController>().access.can(Permissions.commandRead);

/// M10's sensitive actions: theft mode, shown only when the server allows it for this user, and the vehicle's
/// commands (M20, where S06 requests one).
class _SensitiveActions extends StatelessWidget {
  const _SensitiveActions({
    required this.theft,
    required this.vehicleId,
    required this.commands,
    required this.plate,
    required this.offline,
    required this.onChanged,
  });

  final TheftState? theft;
  final String vehicleId;
  final bool commands;
  final String plate;
  final bool offline;
  final Future<void> Function() onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final stolen = VehicleStatusColors.stolen.solid;
    final theft = this.theft;
    return Container(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r3xl),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.sensitiveActions,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.s3),
          if (commands) ...[
            OutlinedButton.icon(
              key: const Key('details.commands'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(AppSizes.button),
              ),
              icon: const Icon(Icons.settings_remote_outlined),
              label: Text(l10n.commandsTitle),
              onPressed: () =>
                  Get.toNamed<void>(AppRoutes.commands, arguments: vehicleId),
            ),
            if (theft != null) const SizedBox(height: AppSpacing.s2),
          ],
          if (theft != null)
            FilledButton.icon(
              key: const Key('details.theft'),
              style: FilledButton.styleFrom(backgroundColor: stolen),
              icon: const Icon(Icons.gpp_maybe_outlined),
              label: Text(
                theft.isActive
                    ? l10n.theftActiveButton
                    : l10n.theftReportButton,
              ),
              onPressed: () async {
                if (theft.isActive) {
                  await Get.toNamed<void>(
                    AppRoutes.theftActive,
                    arguments: theft.vehicleId,
                  );
                  await onChanged();
                  return;
                }
                final on = await showTheftActivateSheet(theft, plate: plate);
                await onChanged();
                if (on) {
                  await Get.toNamed<void>(
                    AppRoutes.theftActive,
                    arguments: theft.vehicleId,
                  );
                }
              },
            ),
          const SizedBox(height: AppSpacing.s2),
          Text(
            l10n.sensitiveNote,
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: AppTextSize.tsm,
            ),
          ),
        ],
      ),
    );
  }
}

class _Links extends StatelessWidget {
  const _Links({required this.vehicleId});

  final String vehicleId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget link(IconData icon, String label, VoidCallback onTap, {Key? key}) {
      return Expanded(
        child: Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.r3xl),
            side: BorderSide(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: key,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                vertical: AppSpacing.s4,
              ),
              child: Column(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primaryTint,
                      borderRadius: BorderRadius.circular(AppRadius.rxl),
                    ),
                    child: Icon(icon, color: AppColors.primary),
                  ),
                  const SizedBox(height: AppSpacing.s2),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        link(
          Icons.route,
          l10n.linkTrips,
          () => Get.toNamed<void>(AppRoutes.trips, arguments: vehicleId),
        ),
        const SizedBox(width: AppSpacing.s2),
        link(
          Icons.notifications_none,
          l10n.linkAlerts,
          () =>
              Get.toNamed<void>(AppRoutes.vehicleAlerts, arguments: vehicleId),
          key: const Key('details.alerts'),
        ),
        const SizedBox(width: AppSpacing.s2),
        link(
          Icons.hexagon_outlined,
          l10n.linkGeofences,
          () => Get.toNamed<void>(AppRoutes.zones, arguments: vehicleId),
        ),
        const SizedBox(width: AppSpacing.s2),
        link(
          Icons.phone_outlined,
          l10n.linkMonitoring,
          () => unawaited(showMonitoringSheet(context)),
        ),
      ],
    );
  }
}

class _DetailsSkeleton extends StatelessWidget {
  const _DetailsSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('details.skeleton'),
      padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
      children: [
        const SkeletonBox(height: 200, radius: AppRadius.r3xl),
        const SizedBox(height: AppSpacing.s4),
        const SkeletonBox(height: 28, width: 160),
        const SizedBox(height: AppSpacing.s4),
        for (var i = 0; i < 3; i++) ...[
          const SkeletonBox(height: 72, radius: AppRadius.r2xl),
          const SizedBox(height: AppSpacing.s3),
        ],
      ],
    );
  }
}
