import 'dart:async';

import 'package:flutter/material.dart';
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
import '../../fleet/domain/entities/fleet_vehicle.dart';
import '../../fleet/presentation/controllers/fleet_controller.dart';
import '../../fleet/presentation/widgets/vehicle_widgets.dart';
import '../../home/presentation/home_format.dart';
import '../../home/presentation/home_page.dart';
import '../domain/theft.dart';
import 'theft_controllers.dart';

class TheftActiveBinding extends Bindings {
  @override
  void dependencies() =>
      Get.lazyPut<TheftActiveController>(TheftActiveController.new);
}

/// M19: a vehicle reported stolen, in a red frame: where it is now, how fresh that is, its speed, the incident, the
/// monitoring centre and ending the mode. Location sharing, the response plan and command states are not here (M19
/// rules 1, 2, 4).
class TheftActivePage extends GetView<TheftActiveController> {
  const TheftActivePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final fleet = Get.isRegistered<FleetController>()
        ? Get.find<FleetController>()
        : null;
    final stolen = VehicleStatusColors.stolen.solid;
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(border: Border.all(color: stolen, width: 4)),
        child: SafeArea(
          child: Obx(() {
            if (controller.ended.value) {
              return _Ended(controller: controller);
            }
            final theft = controller.theft.value;
            if (theft == null) {
              return controller.status.value == ViewStatus.error
                  ? Center(
                      child: StateView(
                        icon: Icons.error_outline,
                        title: l10n.loginErrorGeneric,
                        actions: [
                          OutlinedButton(
                            onPressed: controller.load,
                            child: Text(l10n.retry),
                          ),
                        ],
                      ),
                    )
                  : const Padding(
                      padding: EdgeInsetsDirectional.all(AppSpacing.s4),
                      child: SkeletonBox(height: 300, radius: AppRadius.r3xl),
                    );
            }
            final id = controller.vehicleId ?? theft.vehicleId;
            final vehicle = fleet?.vehicle(id);
            final now = fleet?.now.value ?? DateTime.now().toUtc();
            return _Content(
              controller: controller,
              theft: theft,
              vehicle: vehicle,
              now: now,
              live:
                  fleet != null &&
                  fleet.connection.value == RealtimeState.live &&
                  !(vehicle?.isStaleAt(now) ?? true),
            );
          }),
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({
    required this.controller,
    required this.theft,
    required this.vehicle,
    required this.now,
    required this.live,
  });

  final TheftActiveController controller;
  final TheftState theft;
  final FleetVehicle? vehicle;
  final DateTime now;
  final bool live;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final stolen = VehicleStatusColors.stolen.solid;
    // Red text and icons: the solid red on light, its lighter tone on dark.
    final stolenText = AppColors.dark ? VehicleStatusColors.stolen.ink : stolen;
    final active = theft.active;
    final since = active?.since;
    final minutes = since == null ? null : now.difference(since).inMinutes;
    final title = minutes == null
        ? l10n.theftSinceUnknown
        : minutes < 60
        ? l10n.theftSinceMinutes(minutes < 0 ? 0 : minutes)
        : l10n.theftSinceHours(minutes ~/ 60);
    final fix = vehicle?.lastFixAt;
    final age = fix == null ? null : now.difference(fix);
    final ageColor = age == null
        ? AppColors.textMuted
        : age.inSeconds <= 15
        ? VehicleStatusColors.moving.ink
        : age.inSeconds <= 60
        ? VehicleStatusColors.idle.ink
        : FeedbackColors.danger.solid;
    final offline = vehicle?.isStaleAt(now) ?? true;
    final point = vehicle != null && vehicle!.hasPosition
        ? LatLng(vehicle!.latitude!, vehicle!.longitude!)
        : null;
    final incident = controller.incident.value;
    return ListView(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
      children: [
        Row(
          children: [
            IconButton(
              tooltip: l10n.back,
              icon: const BackButtonIcon(),
              onPressed: Get.back<void>,
            ),
            const Spacer(),
            Container(
              key: const Key('theft.live'),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.s3,
                vertical: AppSpacing.s1,
              ),
              decoration: BoxDecoration(
                color: live
                    ? FeedbackColors.danger.tint
                    : FeedbackColors.warning.tint,
                borderRadius: BorderRadius.circular(AppRadius.rfull),
              ),
              child: Text(
                live ? l10n.liveBadge : l10n.mapReconnecting,
                style: TextStyle(
                  color: live ? stolenText : FeedbackColors.warning.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(color: stolenText),
        ),
        const SizedBox(height: AppSpacing.s1),
        Text(
          [
            ?vehicle?.plate,
            if (vehicle != null && vehicle!.displayName != vehicle!.plate)
              vehicle!.displayName,
            l10n.monitoringFollowing,
          ].join(' · '),
          style: TextStyle(color: AppColors.textMuted),
        ),
        const SizedBox(height: AppSpacing.s3),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.r3xl),
          child: SizedBox(
            height: 260,
            child: MapView(
              key: ValueKey('theft-map-${point?.latitude}-${point?.longitude}'),
              initialCenter:
                  point ??
                  const LatLng(
                    AppConfig.mapDefaultLatitude,
                    AppConfig.mapDefaultLongitude,
                  ),
              initialZoom: point == null ? 11 : 15,
              layers: [
                if (point != null)
                  ClusteredPinLayer(
                    pins: [
                      MapPin(
                        id: 'theft',
                        point: point,
                        size: 60,
                        clusterable: false,
                        child: VehicleMarker(
                          status: offline
                              ? VehicleLiveStatus.offline
                              : VehicleLiveStatus.stolen,
                          heading: vehicle?.heading,
                          selected: true,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.s3),
        Row(
          children: [
            Expanded(
              child: MetricTile(
                label: l10n.lastUpdateLabel,
                value: fix == null
                    ? l10n.noValue
                    : offline
                    ? l10n.lastSeenAgo(agoShort(l10n, fix, now))
                    : agoShort(l10n, fix, now),
                valueColor: ageColor,
              ),
            ),
            const SizedBox(width: AppSpacing.s2),
            Expanded(
              child: MetricTile(
                label: l10n.speedLabel,
                value: vehicle == null || offline
                    ? l10n.noValue
                    : speedText(l10n, vehicle!, now),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s2),
        MetricTile(label: l10n.placeLabel, value: l10n.placeUnknown),
        if (active?.incidentId != null) ...[
          const SizedBox(height: AppSpacing.s3),
          Material(
            color: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.r3xl),
              side: BorderSide(color: stolen),
            ),
            child: ListTile(
              key: const Key('theft.incident'),
              leading: Icon(Icons.shield_outlined, color: stolenText),
              title: Text(
                l10n.incidentNumber(
                  active?.incidentNumber ?? '#${active!.incidentId}',
                ),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: incident == null
                  ? null
                  : Text(incidentStatusLabel(l10n, incident.statusRaw)),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => Get.toNamed<void>(
                AppRoutes.incident,
                arguments: active!.incidentId,
              ),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.s4),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: stolen),
          icon: const Icon(Icons.phone),
          label: Text(l10n.contactMonitoring),
          onPressed: () => unawaited(showMonitoringSheet(context)),
        ),
        if (theft.canCancel) ...[
          const SizedBox(height: AppSpacing.s2),
          OutlinedButton(
            key: const Key('theft.cancel'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(AppSizes.button),
              foregroundColor: stolenText,
              side: BorderSide(color: stolen),
            ),
            onPressed: () async {
              final ended = await showTheftCancelSheet(
                theft.vehicleId,
                plate: vehicle?.plate ?? '',
              );
              if (ended) {
                await controller.load();
              }
            },
            child: Text(l10n.cancelTheft),
          ),
        ],
      ],
    );
  }
}

class _Ended extends StatelessWidget {
  const _Ended({required this.controller});

  final TheftActiveController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final incidentId =
        controller.theft.value?.active?.incidentId ??
        controller.incident.value?.id;
    return Center(
      child: StateView(
        icon: Icons.verified_user_outlined,
        title: l10n.theftEnded,
        actions: [
          if (incidentId != null)
            PrimaryButton(
              label: l10n.openIncidentButton,
              onPressed: () =>
                  Get.offNamed<void>(AppRoutes.incident, arguments: incidentId),
            ),
          TextButton(onPressed: Get.back<void>, child: Text(l10n.back)),
        ],
      ),
    );
  }
}

/// S04, from M10. Returns true when theft mode is on afterwards (the caller opens M19).
Future<bool> showTheftActivateSheet(
  TheftState state, {
  required String plate,
}) async {
  final controller = TheftActivateController(
    vehicleId: state.vehicleId,
    plate: plate,
    state: state,
  );
  final result = await Get.bottomSheet<bool>(
    TheftActivateSheet(controller: controller),
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadius.rsheet),
      ),
    ),
  );
  final activated = controller.activated.value || result == true;
  controller.onClose();
  return activated;
}

class TheftActivateSheet extends StatelessWidget {
  const TheftActivateSheet({super.key, required this.controller});

  final TheftActivateController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Obx(() {
          if (controller.activated.value) {
            return _SheetBody(
              children: [
                InlineMessage(
                  text: l10n.theftActivated,
                  tone: MessageTone.success,
                ),
                const SizedBox(height: AppSpacing.s4),
                PrimaryButton(
                  key: const Key('theft.done'),
                  label: l10n.theftActiveButton,
                  onPressed: () => Get.back<bool>(result: true),
                ),
              ],
            );
          }
          final step = controller.step.value;
          return _SheetBody(
            children: [
              Text(
                l10n.theftStep(step, controller.plate),
                style: TextStyle(color: AppColors.textMuted),
              ),
              const SizedBox(height: AppSpacing.s2),
              ...switch (step) {
                1 => _reasonStep(l10n),
                2 => _incidentStep(l10n),
                _ => _passwordStep(l10n),
              },
              if (_issueText(l10n, controller.issue.value)
                  case final text?) ...[
                const SizedBox(height: AppSpacing.s3),
                InlineMessage(
                  key: const Key('theft.issue'),
                  text: text,
                  tone:
                      controller.issue.value == TheftIssue.offline ||
                          controller.issue.value == TheftIssue.uncertain
                      ? MessageTone.warning
                      : MessageTone.danger,
                ),
                if (controller.issue.value == TheftIssue.offline ||
                    controller.issue.value == TheftIssue.locked)
                  TextButton.icon(
                    icon: const Icon(Icons.phone),
                    label: Text(l10n.callMonitoringButton),
                    onPressed: () => unawaited(showMonitoringSheet(context)),
                  ),
              ],
              const SizedBox(height: AppSpacing.s4),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(AppSizes.button),
                      ),
                      onPressed: controller.busy.value
                          ? null
                          : () {
                              if (!controller.back()) {
                                Get.back<bool>(result: false);
                              }
                            },
                      child: Text(step == 1 ? l10n.cancel : l10n.back),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s3),
                  Expanded(
                    child: step < 3
                        ? PrimaryButton(
                            key: const Key('theft.next'),
                            label: l10n.nextButton,
                            onPressed: controller.next,
                          )
                        : FilledButton(
                            key: const Key('theft.activate'),
                            style: FilledButton.styleFrom(
                              backgroundColor: VehicleStatusColors.stolen.solid,
                            ),
                            onPressed:
                                controller.busy.value ||
                                    controller.issue.value == TheftIssue.locked
                                ? null
                                : () => unawaited(controller.activate()),
                            child: Text(
                              controller.busy.value
                                  ? l10n.pleaseWait
                                  : l10n.theftActivate,
                            ),
                          ),
                  ),
                ],
              ),
            ],
          );
        }),
      ),
    );
  }

  List<Widget> _reasonStep(AppLocalizations l10n) {
    final reasons = {
      TheftReason.notInPlace: l10n.reasonNotInPlace,
      TheftReason.driverReported: l10n.reasonDriverReported,
      TheftReason.suspiciousMovement: l10n.reasonSuspicious,
      TheftReason.other: l10n.reasonOther,
    };
    return [
      Text(
        l10n.theftReasonTitle,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: AppTextSize.txl,
        ),
      ),
      Text(l10n.theftIntro, style: TextStyle(color: AppColors.textMuted)),
      RadioGroup<TheftReason>(
        groupValue: controller.reason.value,
        onChanged: (value) =>
            controller.reason.value = value ?? controller.reason.value,
        child: Column(
          children: [
            for (final entry in reasons.entries)
              RadioListTile<TheftReason>(
                key: Key('theft.reason.${entry.key.name}'),
                value: entry.key,
                title: Text(entry.value),
              ),
          ],
        ),
      ),
      LabeledField(
        label: l10n.theftDetails,
        child: TextField(
          key: const Key('theft.details'),
          controller: controller.details,
          maxLength: 500,
          maxLines: 3,
          decoration: InputDecoration(
            errorText: controller.detailsInvalid.value
                ? l10n.theftDetailsRequired
                : null,
          ),
        ),
      ),
    ];
  }

  List<Widget> _incidentStep(AppLocalizations l10n) {
    return [
      Text(
        l10n.theftIncidentTitle,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: AppTextSize.txl,
        ),
      ),
      RadioGroup<String?>(
        groupValue: controller.linkIncidentId.value,
        onChanged: (value) => controller.linkIncidentId.value = value,
        child: Column(
          children: [
            RadioListTile<String?>(
              key: const Key('theft.incident.new'),
              value: null,
              title: Text(l10n.theftNewIncident),
            ),
            for (final incident in controller.linkable)
              RadioListTile<String?>(
                value: incident.id,
                title: Text(
                  '${l10n.theftLinkIncident}: ${incident.number ?? incident.id}',
                ),
                subtitle: incident.title == null ? null : Text(incident.title!),
              ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _passwordStep(AppLocalizations l10n) {
    return [
      Text(
        l10n.confirmIdentity,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: AppTextSize.txl,
        ),
      ),
      const SizedBox(height: AppSpacing.s3),
      LabeledField(
        label: l10n.passwordLabel,
        child: TextField(
          key: const Key('theft.password'),
          controller: controller.password,
          obscureText: true,
          enabled:
              !controller.busy.value &&
              controller.issue.value != TheftIssue.locked,
          autofillHints: const [AutofillHints.password],
        ),
      ),
    ];
  }

  String? _issueText(AppLocalizations l10n, TheftIssue? issue) =>
      switch (issue) {
        TheftIssue.wrongPassword =>
          controller.attemptsLeft.value < TheftActivateController.maxAttempts
              ? l10n.wrongPasswordLeft(controller.attemptsLeft.value)
              : l10n.passwordRequired,
        TheftIssue.locked => l10n.reauthLocked,
        TheftIssue.checkFailed => l10n.reauthFailed,
        TheftIssue.offline => l10n.theftOffline,
        TheftIssue.notAllowed => l10n.theftNotAllowed,
        TheftIssue.uncertain => l10n.theftUncertain,
        TheftIssue.generic => l10n.loginErrorGeneric,
        null => null,
      };
}

/// S05, from M19. Returns true when theft mode is off afterwards.
Future<bool> showTheftCancelSheet(
  String vehicleId, {
  required String plate,
}) async {
  final controller = TheftCancelController(vehicleId: vehicleId);
  await Get.bottomSheet<bool>(
    TheftCancelSheet(controller: controller, plate: plate),
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadius.rsheet),
      ),
    ),
  );
  final done = controller.done.value;
  controller.onClose();
  return done;
}

class TheftCancelSheet extends StatelessWidget {
  const TheftCancelSheet({
    super.key,
    required this.controller,
    required this.plate,
  });

  final TheftCancelController controller;
  final String plate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final reasons = {
      TheftEndReason.recovered: l10n.endRecovered,
      TheftEndReason.falseReport: l10n.endFalseReport,
      TheftEndReason.other: l10n.endOther,
    };
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Obx(() {
          if (controller.done.value) {
            return _SheetBody(
              children: [
                InlineMessage(
                  text: l10n.theftCancelled,
                  tone: MessageTone.success,
                ),
                const SizedBox(height: AppSpacing.s4),
                PrimaryButton(
                  key: const Key('theft.cancel.close'),
                  label: l10n.back,
                  onPressed: () => Get.back<bool>(result: true),
                ),
              ],
            );
          }
          final issue = controller.issue.value;
          return _SheetBody(
            children: [
              Text(
                l10n.theftCancelTitle,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: AppTextSize.txl,
                ),
              ),
              if (plate.isNotEmpty)
                Text(plate, style: TextStyle(color: AppColors.textMuted)),
              RadioGroup<TheftEndReason>(
                groupValue: controller.reason.value,
                onChanged: (value) =>
                    controller.reason.value = value ?? controller.reason.value,
                child: Column(
                  children: [
                    for (final entry in reasons.entries)
                      RadioListTile<TheftEndReason>(
                        value: entry.key,
                        title: Text(entry.value),
                      ),
                  ],
                ),
              ),
              LabeledField(
                label: l10n.passwordLabel,
                child: TextField(
                  key: const Key('theft.cancel.password'),
                  controller: controller.password,
                  obscureText: true,
                  decoration: InputDecoration(
                    errorText: controller.passwordMissing.value
                        ? l10n.passwordRequired
                        : null,
                  ),
                ),
              ),
              if (issue != null) ...[
                const SizedBox(height: AppSpacing.s3),
                InlineMessage(
                  text: switch (issue) {
                    TheftIssue.wrongPassword => l10n.wrongPasswordLeft(
                      controller.attemptsLeft.value,
                    ),
                    TheftIssue.locked => l10n.reauthLocked,
                    TheftIssue.offline => l10n.cancelNeedsConnection,
                    TheftIssue.notAllowed => l10n.theftNotAllowed,
                    _ => l10n.loginErrorGeneric,
                  },
                ),
              ],
              const SizedBox(height: AppSpacing.s4),
              FilledButton(
                key: const Key('theft.cancel.submit'),
                style: FilledButton.styleFrom(
                  backgroundColor: VehicleStatusColors.stolen.solid,
                ),
                onPressed: controller.busy.value || issue == TheftIssue.locked
                    ? null
                    : () => unawaited(controller.submit()),
                child: Text(
                  controller.busy.value ? l10n.pleaseWait : l10n.cancelTheft,
                ),
              ),
              TextButton(
                onPressed: () => Get.back<bool>(result: false),
                child: Text(l10n.back),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _SheetBody extends StatelessWidget {
  const _SheetBody({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSizes.pagePadding,
        AppSpacing.s5,
        AppSizes.pagePadding,
        AppSpacing.s4,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}
