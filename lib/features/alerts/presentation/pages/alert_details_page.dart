import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';

import '../../../../app/app_routes.dart';
import '../../../../core/map/map_view.dart';
import '../../../../core/state/view_status.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../fleet/presentation/controllers/fleet_controller.dart';
import '../../../home/presentation/home_format.dart';
import '../../../home/presentation/home_page.dart';
import '../../../incidents/domain/entities/incident.dart';
import '../../domain/entities/alert.dart';
import '../controllers/alert_details_controller.dart';
import '../controllers/alerts_feed_controller.dart';
import '../widgets/alert_format.dart';

class AlertDetailsBinding extends Bindings {
  @override
  void dependencies() =>
      Get.lazyPut<AlertDetailsController>(AlertDetailsController.new);
}

/// M15: one alert: where it happened, severity, state, the facts and the linked incident. The mobile app never
/// acknowledges or resolves an alert (M14 rule 1): the monitoring centre and the web do.
class AlertDetailsPage extends GetView<AlertDetailsController> {
  const AlertDetailsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: Obx(() {
        final alert = controller.alert.value;
        if (alert == null) {
          final status = controller.status.value;
          return SafeArea(
            child: status == ViewStatus.error
                ? _Failure(controller: controller)
                : const _Skeleton(),
          );
        }
        final typeNames = Get.isRegistered<AlertsFeedController>()
            ? Get.find<AlertsFeedController>().typeNames
            : const <String, String>{};
        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _LocationMap(alert: alert),
                  Padding(
                    padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            SeverityBadge(severity: alert.severity),
                            const SizedBox(width: AppSpacing.s2),
                            Text(
                              alertStatusLabel(l10n, alert),
                              style: TextStyle(color: AppColors.textMuted),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.s2),
                        Text(
                          alertTitle(l10n, alert, typeNames),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        if (alert.detectedAt case final at?)
                          Text(
                            '${dayLabel(l10n, at, DateTime.now())} ${clockTime(at)}',
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontFamily: AppFonts.mono,
                              fontFamilyFallback: AppFonts.monoFallback,
                            ),
                          ),
                        const SizedBox(height: AppSpacing.s4),
                        _Facts(alert: alert),
                        if (alert.incidentId != null) ...[
                          const SizedBox(height: AppSpacing.s4),
                          _IncidentCard(
                            incidentId: alert.incidentId!,
                            incident: controller.incident.value,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
                child: Row(
                  children: [
                    if (alert.vehicleId != null) ...[
                      Expanded(
                        child: OutlinedButton(
                          key: const Key('alert.openVehicle'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(AppSizes.button),
                          ),
                          onPressed: () => Get.toNamed<void>(
                            AppRoutes.vehicleDetails,
                            arguments: alert.vehicleId,
                          ),
                          child: Text(l10n.openVehicle),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s3),
                    ],
                    Expanded(
                      child: PrimaryButton(
                        label: l10n.callMonitoringButton,
                        onPressed: () =>
                            unawaited(showMonitoringSheet(context)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _LocationMap extends StatelessWidget {
  const _LocationMap({required this.alert});

  final AlertOccurrence alert;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lat = alert.latitude;
    final lon = alert.longitude;
    final colors = severityColors(alert.severity?.toUpperCase());
    return SizedBox(
      height: 240,
      child: Stack(
        children: [
          Positioned.fill(
            child: lat == null || lon == null
                ? Container(
                    color: AppColors.surfaceMuted,
                    alignment: Alignment.center,
                    child: Text(
                      l10n.locationUnavailable,
                      key: const Key('alert.noLocation'),
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  )
                : MapView(
                    initialCenter: LatLng(lat, lon),
                    initialZoom: 15,
                    layers: [
                      ClusteredPinLayer(
                        pins: [
                          MapPin(
                            id: alert.id,
                            point: LatLng(lat, lon),
                            size: 52,
                            clusterable: false,
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: colors.solid.withValues(alpha: 0.25),
                              ),
                              padding: const EdgeInsets.all(6),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: colors.solid,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 3,
                                  ),
                                ),
                              ),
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
            child: Material(
              color: AppColors.surface,
              elevation: 2,
              borderRadius: BorderRadius.circular(AppRadius.r2xl),
              child: IconButton(
                tooltip: l10n.back,
                icon: const BackButtonIcon(),
                onPressed: Get.back<void>,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Facts extends StatelessWidget {
  const _Facts({required this.alert});

  final AlertOccurrence alert;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final fleet = Get.isRegistered<FleetController>()
        ? Get.find<FleetController>()
        : null;
    final vehicle = alert.vehicleId == null
        ? null
        : fleet?.vehicle(alert.vehicleId!);
    // The driver at the time of the alert is known by id only: the name is shown when that driver is still the
    // vehicle's driver, never a guess.
    final driver = alert.driverId == null
        ? l10n.noValue
        : alert.driverId == vehicle?.driverId
        ? vehicle?.driverName
        : null;
    final rows = <(String, String)>[
      if (vehicle != null)
        (
          l10n.factVehicle,
          vehicle.displayName == vehicle.plate
              ? vehicle.plate
              : '${vehicle.plate} · ${vehicle.displayName}',
        ),
      if (driver != null) (l10n.factDriver, driver),
      if (alert.speedKmh != null)
        (
          l10n.factSpeedAtTime,
          l10n.speedValue(alert.speedKmh!.round().toString()),
        ),
      (l10n.factRepeat, l10n.repeatValue(alert.occurrenceCount)),
      (l10n.factStatus, alertStatusLabel(l10n, alert)),
    ];
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r3xl),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) Divider(height: 1, color: AppColors.divider),
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.s4,
                vertical: AppSpacing.s4,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      rows[i].$1,
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  ),
                  Flexible(
                    child: Text(
                      rows[i].$2,
                      textAlign: TextAlign.end,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _IncidentCard extends StatelessWidget {
  const _IncidentCard({required this.incidentId, required this.incident});

  final String incidentId;
  final Incident? incident;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final number = incident?.incidentNumber ?? '#$incidentId';
    return Container(
      key: const Key('alert.incident'),
      padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r3xl),
        border: Border.all(color: FeedbackColors.danger.solid),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: FeedbackColors.danger.tint,
              borderRadius: BorderRadius.circular(AppRadius.r2xl),
            ),
            child: Icon(
              Icons.warning_amber_rounded,
              color: FeedbackColors.danger.solid,
            ),
          ),
          const SizedBox(width: AppSpacing.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.incidentNumber(number),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (incident != null)
                  Text(
                    incidentStatusLabel(l10n, incident!.statusRaw),
                    style: TextStyle(color: AppColors.textMuted),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Failure extends StatelessWidget {
  const _Failure({required this.controller});

  final AlertDetailsController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final notFound = controller.notFound;
    return Center(
      child: StateView(
        icon: notFound ? Icons.search_off : Icons.error_outline,
        title: notFound ? l10n.alertNotAvailable : l10n.alertsLoadError,
        body: notFound ? l10n.alertNotAvailableBody : null,
        actions: [
          OutlinedButton(onPressed: Get.back<void>, child: Text(l10n.back)),
        ],
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
      children: [
        const SkeletonBox(height: 200, radius: AppRadius.r3xl),
        const SizedBox(height: AppSpacing.s4),
        const SkeletonBox(height: 28, width: 200),
        const SizedBox(height: AppSpacing.s4),
        for (var i = 0; i < 4; i++) ...[
          const SkeletonBox(height: 52, radius: AppRadius.r2xl),
          const SizedBox(height: AppSpacing.s2),
        ],
      ],
    );
  }
}
