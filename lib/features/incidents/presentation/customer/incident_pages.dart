import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/app_routes.dart';
import '../../../../core/state/view_status.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../alerts/presentation/widgets/alert_format.dart';
import '../../../fleet/presentation/controllers/fleet_controller.dart';
import '../../../home/presentation/home_format.dart';
import '../../../home/presentation/home_page.dart';
import '../../domain/entities/incident.dart';
import 'incident_customer_controllers.dart';

class IncidentsBinding extends Bindings {
  @override
  void dependencies() =>
      Get.lazyPut<IncidentsFeedController>(IncidentsFeedController.new);
}

class IncidentBinding extends Bindings {
  @override
  void dependencies() =>
      Get.lazyPut<CustomerIncidentController>(CustomerIncidentController.new);
}

/// The type to show: «سرقة» for a theft, else the catalogue name, else the code.
String incidentTitle(AppLocalizations l10n, Incident incident) =>
    isTheftIncident(incident)
    ? l10n.incidentTypeTheft
    : (incident.typeName ?? incident.incidentType);

/// The state with the resolution, for a closed incident (M17: «مغلق · استرجاع»).
String incidentStateText(AppLocalizations l10n, Incident incident) {
  final label = incidentStatusLabel(l10n, incident.statusRaw);
  final resolution = incident.resolution;
  return incident.status == IncidentStatus.closed && resolution != null
      ? '$label · $resolution'
      : label;
}

/// Opens an incident: a theft with theft mode on goes to M19, anything else to M18 (M17).
void openIncident(Incident incident) {
  final vehicleId = incident.vehicleId;
  if (isTheftIncident(incident) &&
      isIncidentOpen(incident) &&
      vehicleId != null) {
    unawaited(Get.toNamed<void>(AppRoutes.theftActive, arguments: vehicleId));
    return;
  }
  unawaited(Get.toNamed<void>(AppRoutes.incident, arguments: incident.id));
}

/// M17: open incidents, then the recent closed ones, with the all / open / closed tabs.
class IncidentsPage extends GetView<IncidentsFeedController> {
  const IncidentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: l10n.back,
          icon: const BackButtonIcon(),
          onPressed: Get.back<void>,
        ),
        title: Text(l10n.incidentsTitle),
      ),
      body: Obx(() {
        final status = controller.status.value;
        final tab = controller.tab.value;
        final open = tab == IncidentTab.closed ? <Incident>[] : controller.open;
        final closed = tab == IncidentTab.open
            ? <Incident>[]
            : controller.closed;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (controller.offline.value && controller.lastSync.value != null)
              StatusStrip(
                text: l10n.offlineBanner(clockTime(controller.lastSync.value!)),
              ),
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.s4,
              ),
              child: SegmentedButton<IncidentTab>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: IncidentTab.all,
                    label: Text(l10n.incidentsTabAll),
                  ),
                  ButtonSegment(
                    value: IncidentTab.open,
                    label: Text(l10n.incidentsTabOpen),
                  ),
                  ButtonSegment(
                    value: IncidentTab.closed,
                    label: Text(l10n.incidentsTabClosed),
                  ),
                ],
                selected: {tab},
                onSelectionChanged: (value) =>
                    controller.tab.value = value.first,
              ),
            ),
            const SizedBox(height: AppSpacing.s2),
            Expanded(
              child: RefreshIndicator(
                onRefresh: controller.load,
                child: switch (status) {
                  ViewStatus.loading ||
                  ViewStatus.idle when controller.items.isEmpty => ListView(
                    padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
                    children: [
                      for (var i = 0; i < 5; i++) ...[
                        const SkeletonBox(height: 76, radius: AppRadius.r3xl),
                        const SizedBox(height: AppSpacing.s3),
                      ],
                    ],
                  ),
                  ViewStatus.error when controller.items.isEmpty => ListView(
                    children: [
                      const SizedBox(height: AppSpacing.s12),
                      StateView(
                        icon: Icons.error_outline,
                        title: l10n.incidentsLoadError,
                        actions: [
                          OutlinedButton(
                            onPressed: () => unawaited(controller.load()),
                            child: Text(l10n.retry),
                          ),
                        ],
                      ),
                    ],
                  ),
                  _ when open.isEmpty && closed.isEmpty => ListView(
                    children: [
                      const SizedBox(height: AppSpacing.s12),
                      StateView(
                        icon: Icons.verified_user_outlined,
                        title: l10n.incidentsEmpty,
                        body: l10n.incidentsEmptyBody,
                      ),
                    ],
                  ),
                  _ => ListView(
                    key: const Key('incidents.list'),
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
                    children: [
                      if (open.isNotEmpty) ...[
                        _Section(l10n.incidentsSectionOpen),
                        for (final incident in open)
                          IncidentRow(
                            incident: incident,
                            now: controller.now.value,
                          ),
                      ],
                      if (closed.isNotEmpty) ...[
                        _Section(l10n.incidentsSectionRecent),
                        for (final incident in closed)
                          IncidentRow(
                            incident: incident,
                            now: controller.now.value,
                          ),
                      ],
                    ],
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

class _Section extends StatelessWidget {
  const _Section(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: AppSpacing.s2),
      child: Text(
        title,
        style: TextStyle(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// One incident: type with its icon, number · plate · age (or date), state badge.
class IncidentRow extends StatelessWidget {
  const IncidentRow({super.key, required this.incident, required this.now});

  final Incident incident;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final open = isIncidentOpen(incident);
    final theft = isTheftIncident(incident);
    final colors = !open
        ? FeedbackColors.neutral
        : theft
        ? VehicleStatusColors.stolen
        : severityColors(incident.severity?.toUpperCase());
    final fleet = Get.isRegistered<FleetController>()
        ? Get.find<FleetController>()
        : null;
    final plate = incident.vehicleId == null
        ? null
        : fleet?.vehicle(incident.vehicleId!)?.plate;
    final at = incident.detectedAt;
    final when = at == null
        ? null
        : open
        ? since(l10n, at, now: now)
        : '${isoDay(at)} ${clockTime(at)}';
    final second = [?incident.incidentNumber, ?plate, ?when].join(' · ');
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AppSpacing.s3),
      child: Material(
        key: Key('incident-${incident.id}'),
        color: AppColors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.r3xl),
          side: BorderSide(
            color: theft && open
                ? VehicleStatusColors.stolen.solid
                : AppColors.border,
          ),
        ),
        child: InkWell(
          onTap: () => openIncident(incident),
          child: Padding(
            padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: colors.tint == colors.solid
                        ? colors.solid
                        : colors.tint,
                    borderRadius: BorderRadius.circular(AppRadius.r2xl),
                  ),
                  child: Icon(
                    theft ? Icons.gpp_maybe_outlined : Icons.shield_outlined,
                    color: colors.tint == colors.solid
                        ? Colors.white
                        : colors.ink,
                  ),
                ),
                const SizedBox(width: AppSpacing.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        incidentTitle(l10n, incident),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      if (second.isNotEmpty)
                        Text(
                          second,
                          style: TextStyle(color: AppColors.textMuted),
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpacing.s2,
                    vertical: AppSpacing.s1,
                  ),
                  decoration: BoxDecoration(
                    color: open
                        ? FeedbackColors.warning.tint
                        : AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(AppRadius.rmd),
                  ),
                  child: Text(
                    incidentStateText(l10n, incident),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: AppTextSize.tsm,
                      color: open
                          ? FeedbackColors.warning.ink
                          : AppColors.textMuted,
                    ),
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

/// M18 for a customer: the incident's progress, severity, who handles it and its key events.
///
/// The backend keeps one kind of note, internal to monitoring, so there is no shared message thread: notes, step
/// names and descriptions are never shown here, and «send a message» is replaced by calling the monitoring centre
/// (docs/QUESTIONS.md).
class IncidentPage extends GetView<CustomerIncidentController> {
  const IncidentPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: l10n.back,
          icon: const BackButtonIcon(),
          onPressed: Get.back<void>,
        ),
        title: Obx(
          () => Text(
            controller.incident.value?.incidentNumber ?? l10n.incidentsTitle,
          ),
        ),
      ),
      body: Obx(() {
        final incident = controller.incident.value;
        if (incident == null) {
          if (controller.status.value == ViewStatus.error) {
            return Center(
              child: StateView(
                icon: controller.notFound
                    ? Icons.search_off
                    : Icons.error_outline,
                title: controller.notFound
                    ? l10n.incidentNotAvailable
                    : l10n.incidentsLoadError,
                actions: [
                  OutlinedButton(
                    onPressed: Get.back<void>,
                    child: Text(l10n.back),
                  ),
                ],
              ),
            );
          }
          return ListView(
            padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
            children: [
              for (var i = 0; i < 4; i++) ...[
                const SkeletonBox(height: 80, radius: AppRadius.r3xl),
                const SizedBox(height: AppSpacing.s3),
              ],
            ],
          );
        }
        final open = isIncidentOpen(incident);
        final claimed =
            incident.claimedBy != null || incident.assignedTo != null;
        return ListView(
          padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
          children: [
            Text(
              incidentTitle(l10n, incident),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.s2),
            Wrap(
              spacing: AppSpacing.s2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SeverityBadge(severity: incident.severity),
                Text(
                  incidentStateText(l10n, incident),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s4),
            _Card(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.incidentResponsible,
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    ),
                    Text(
                      claimed ? l10n.monitoringCentre : l10n.awaitingClaim,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s4),
            Text(
              l10n.progressTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.s2),
            _Progress(incident: incident),
            const SizedBox(height: AppSpacing.s4),
            Text(
              l10n.eventsTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.s2),
            _Events(incident: incident),
            const SizedBox(height: AppSpacing.s4),
            InlineMessage(
              text: open ? l10n.messagesUnavailable : l10n.incidentClosedNotice,
              tone: MessageTone.info,
            ),
            const SizedBox(height: AppSpacing.s3),
            PrimaryButton(
              key: const Key('incident.call'),
              icon: Icons.phone_outlined,
              label: l10n.callMonitoringButton,
              onPressed: () => unawaited(showMonitoringSheet(context)),
            ),
            if (incident.vehicleId != null) ...[
              const SizedBox(height: AppSpacing.s2),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(AppSizes.button),
                ),
                onPressed: () => Get.toNamed<void>(
                  AppRoutes.vehicleDetails,
                  arguments: incident.vehicleId,
                ),
                child: Text(l10n.openVehicle),
              ),
            ],
          ],
        );
      }),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r3xl),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(children: children),
    );
  }
}

/// New → in progress → escalated → resolved; closed and false alarm are a final badge (M18).
class _Progress extends StatelessWidget {
  const _Progress({required this.incident});

  final Incident incident;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final stage = switch (incident.status) {
      IncidentStatus.newIncident => 0,
      IncidentStatus.acknowledged ||
      IncidentStatus.inProgress ||
      IncidentStatus.actionPending => 1,
      IncidentStatus.escalated => 2,
      IncidentStatus.resolved ||
      IncidentStatus.closed ||
      IncidentStatus.falsePositive => 3,
      IncidentStatus.unknown => 0,
    };
    final labels = [
      l10n.incidentStatusNew,
      l10n.incidentStatusInProgress,
      l10n.incidentStatusEscalated,
      l10n.incidentStatusResolved,
    ];
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: Column(
              children: [
                Container(
                  height: 6,
                  margin: const EdgeInsetsDirectional.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: i <= stage ? AppColors.primary : AppColors.border,
                    borderRadius: BorderRadius.circular(AppRadius.rfull),
                  ),
                ),
                const SizedBox(height: AppSpacing.s1),
                Text(
                  labels[i],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: AppTextSize.txs,
                    fontWeight: i == stage ? FontWeight.w700 : FontWeight.w400,
                    color: i <= stage ? AppColors.text : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// The timeline events a customer may see (M18), newest first. Notes and anything internal are left out, and no
/// free text from the timeline is shown.
class _Events extends StatelessWidget {
  const _Events({required this.incident});

  final Incident incident;

  static String? labelOf(AppLocalizations l10n, String action) =>
      switch (action.toUpperCase()) {
        'CREATED' => l10n.eventCreated,
        'CLAIMED' || 'ASSIGNED' => l10n.eventClaimed,
        'VERIFIED' => l10n.eventVerified,
        'WORK_STARTED' => l10n.eventWorkStarted,
        'ESCALATED' => l10n.eventEscalated,
        'ACTION_REQUESTED' => l10n.eventActionRequested,
        'ACTION_APPROVED' => l10n.eventActionApproved,
        'ACTION_REJECTED' => l10n.eventActionRejected,
        'ACTION_EXECUTED' || 'ACTION_PERFORMED' => l10n.eventActionExecuted,
        'RESOLVED' => l10n.eventResolved,
        'CLOSED' || 'REVIEW_APPROVED' => l10n.eventClosed,
        'FALSE_POSITIVE' => l10n.eventFalsePositive,
        'REOPENED' => l10n.eventReopened,
        'STATUS_CHANGED' => l10n.eventStatusChanged,
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final events = [
      for (final entry in incident.timeline)
        if (labelOf(l10n, entry.action) case final label?)
          (label: label, at: entry.performedAt),
    ]..sort((a, b) => (b.at ?? DateTime(0)).compareTo(a.at ?? DateTime(0)));
    if (events.isEmpty) {
      return Text(l10n.noValue, style: TextStyle(color: AppColors.textMuted));
    }
    return _Card(
      children: [
        for (var i = 0; i < events.length; i++) ...[
          if (i > 0) Divider(height: AppSpacing.s4, color: AppColors.divider),
          Row(
            children: [
              Icon(Icons.circle, size: 8, color: AppColors.primary),
              const SizedBox(width: AppSpacing.s2),
              Expanded(child: Text(events[i].label)),
              if (events[i].at case final at?)
                Text(
                  '${isoDay(at)} ${clockTime(at)}',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontFamily: AppFonts.mono,
                    fontFamilyFallback: AppFonts.monoFallback,
                    fontSize: AppTextSize.txs,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
