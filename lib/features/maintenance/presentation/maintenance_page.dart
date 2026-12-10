import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart' show NumberFormat;

import '../../../app/app_routes.dart';
import '../../../core/state/view_status.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../home/presentation/home_format.dart';
import '../domain/maintenance.dart';
import 'maintenance_controller.dart';

class MaintenanceBinding extends Bindings {
  @override
  void dependencies() =>
      Get.lazyPut<MaintenanceBoardController>(MaintenanceBoardController.new);
}

final _thousands = NumberFormat('#,##0', 'en');

String stageLabel(AppLocalizations l10n, MaintenanceStage stage) =>
    switch (stage) {
      MaintenanceStage.overdue => l10n.stageOverdue,
      MaintenanceStage.due => l10n.stageDue,
      MaintenanceStage.upcoming => l10n.stageUpcoming,
    };

/// The badge colours of M21: red overdue, amber due, blue upcoming.
StatusColor stageColors(MaintenanceStage stage) => switch (stage) {
  MaintenanceStage.overdue => FeedbackColors.danger,
  MaintenanceStage.due => FeedbackColors.warning,
  MaintenanceStage.upcoming => FeedbackColors.info,
};

/// «متأخرة بـ 620 كم», «باقي 9 يوم»: the condition closest to due.
String? cardRemaining(AppLocalizations l10n, MaintenanceCard card) {
  final overdue = card.stage == MaintenanceStage.overdue;
  if (card.byKm) {
    final km = _thousands.format(card.remainingKm!.abs().round());
    return overdue ? l10n.maintenanceOverdueKm(km) : l10n.maintenanceDueKm(km);
  }
  final days = card.remainingDays;
  if (days == null) {
    return null;
  }
  return overdue
      ? l10n.maintenanceOverdueDays(days.abs())
      : l10n.maintenanceDueDays(days);
}

/// «(كان) مستحق عند 96,000 كم» or «(كان) مستحق 2026-09-20».
String? cardDueLine(AppLocalizations l10n, MaintenanceCard card) {
  final overdue = card.stage == MaintenanceStage.overdue;
  final km = card.nextDueKm;
  if (card.byKm && km != null) {
    final text = _thousands.format(km.round());
    return overdue ? l10n.wasDueAtKm(text) : l10n.dueAtKm(text);
  }
  final date = card.nextDueDate;
  if (date != null) {
    final text = isoDay(date);
    return overdue ? l10n.wasDueOn(text) : l10n.dueOn(text);
  }
  if (km != null) {
    final text = _thousands.format(km.round());
    return overdue ? l10n.wasDueAtKm(text) : l10n.dueAtKm(text);
  }
  return null;
}

/// M21: maintenance plans by state and the documents that expire within 30 days. Read only: plans are added and
/// completed on the web.
class MaintenancePage extends GetView<MaintenanceBoardController> {
  const MaintenancePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.moreMaintenance)),
      body: Obx(() {
        final status = controller.status.value;
        if (controller.cards.isEmpty &&
            controller.documents.isEmpty &&
            (status == ViewStatus.idle || status == ViewStatus.loading)) {
          return ListView(
            key: const Key('maintenance.skeleton'),
            padding: const EdgeInsetsDirectional.all(AppSizes.pagePadding),
            children: [
              const SkeletonBox(height: 46, radius: AppRadius.r2xl),
              const SizedBox(height: AppSpacing.s4),
              for (var i = 0; i < 4; i++) ...[
                const SkeletonBox(height: 84, radius: AppRadius.r2xl),
                const SizedBox(height: AppSpacing.s3),
              ],
            ],
          );
        }
        if (status == ViewStatus.error) {
          return Center(
            child: StateView(
              icon: Icons.error_outline,
              title: l10n.maintenanceLoadError,
              actions: [
                OutlinedButton(
                  onPressed: () => unawaited(controller.load()),
                  child: Text(l10n.retry),
                ),
              ],
            ),
          );
        }
        final stage = controller.stage.value;
        final visible = controller.visible;
        final synced = controller.lastSync.value;
        return RefreshIndicator(
          onRefresh: controller.load,
          child: ListView(
            padding: const EdgeInsetsDirectional.all(AppSizes.pagePadding),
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
              _StageTabs(controller: controller),
              const SizedBox(height: AppSpacing.s3),
              if (controller.partial.value) ...[
                InlineMessage(
                  key: const Key('maintenance.partial'),
                  text: l10n.maintenancePartial,
                  tone: MessageTone.info,
                ),
                const SizedBox(height: AppSpacing.s3),
              ],
              if (visible.isEmpty)
                Padding(
                  key: const Key('maintenance.tabEmpty'),
                  padding: const EdgeInsetsDirectional.symmetric(
                    vertical: AppSpacing.s6,
                  ),
                  child: Text(
                    switch (stage) {
                      MaintenanceStage.overdue => l10n.emptyOverdue,
                      MaintenanceStage.due => l10n.emptyDue,
                      MaintenanceStage.upcoming => l10n.emptyUpcoming,
                    },
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                ),
              for (final card in visible) ...[
                _PlanCard(card: card),
                const SizedBox(height: AppSpacing.s2),
              ],
              if (controller.documents.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.s3),
                Text(
                  l10n.expiringDocuments,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: AppTextSize.tlg,
                  ),
                ),
                const SizedBox(height: AppSpacing.s2),
                _Documents(items: controller.documents),
              ],
            ],
          ),
        );
      }),
    );
  }
}

class _StageTabs extends StatelessWidget {
  const _StageTabs({required this.controller});

  final MaintenanceBoardController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final selected = controller.stage.value;
    return Container(
      padding: const EdgeInsetsDirectional.all(3),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.rxl),
      ),
      child: Row(
        children: [
          for (final stage in MaintenanceStage.values)
            Expanded(
              child: Semantics(
                selected: stage == selected,
                button: true,
                child: Material(
                  key: Key('maintenance.tab.${stage.name}'),
                  color: stage == selected
                      ? AppColors.surface
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.rlg),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.rlg),
                    onTap: () => controller.select(stage),
                    child: SizedBox(
                      height: AppSizes.touchTarget,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              stageLabel(l10n, stage),
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: stage == selected
                                    ? AppColors.text
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.s1),
                          _CountPill(
                            count: controller.count(stage),
                            stage: stage,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CountPill extends StatelessWidget {
  const _CountPill({required this.count, required this.stage});

  final int count;
  final MaintenanceStage stage;

  @override
  Widget build(BuildContext context) {
    final strong = stage != MaintenanceStage.upcoming && count > 0;
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      height: 20,
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: strong ? stageColors(stage).solid : AppColors.borderStrong,
        borderRadius: BorderRadius.circular(AppRadius.rfull),
      ),
      child: Text(
        '$count',
        style: TextStyle(
          fontSize: AppTextSize.txs,
          fontWeight: FontWeight.w700,
          color: strong ? Colors.white : AppColors.text,
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.card});

  final MaintenanceCard card;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = stageColors(card.stage);
    final remaining = cardRemaining(l10n, card);
    final dueLine = cardDueLine(l10n, card);
    final progress = card.progress.clamp(0.0, 1.0);
    return Material(
      key: Key('maintenance.card.${card.vehicle.id}.${card.planId}'),
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.r2xl),
        side: BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Get.toNamed<void>(
          AppRoutes.vehicleDetails,
          arguments: card.vehicle.id,
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.s4,
            vertical: AppSpacing.s3,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      card.name?.trim().isNotEmpty == true
                          ? card.name!
                          : maintenanceLabel(l10n, card.maintenanceType),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: AppTextSize.tmd,
                      ),
                    ),
                  ),
                  if (remaining != null)
                    Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: AppSpacing.s2,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: colors.tint,
                        borderRadius: BorderRadius.circular(AppRadius.rsm),
                      ),
                      child: Text(
                        remaining,
                        style: TextStyle(
                          color: colors.ink,
                          fontWeight: FontWeight.w700,
                          fontSize: AppTextSize.tsm,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.s1),
              Text(
                [
                  card.vehicle.plate,
                  if (card.vehicle.name case final name?
                      when name.isNotEmpty && name != card.vehicle.plate)
                    name,
                  ?dueLine,
                ].join(' · '),
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: AppTextSize.tsm,
                ),
              ),
              const SizedBox(height: AppSpacing.s2),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  color: card.stage == MaintenanceStage.upcoming
                      ? AppColors.primary
                      : colors.solid,
                  backgroundColor: AppColors.surfaceMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Documents extends StatelessWidget {
  const _Documents({required this.items});

  final List<ExpiringItem> items;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r2xl),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (index, item) in items.indexed) ...[
            if (index > 0) Divider(height: 1, color: AppColors.divider),
            _DocumentRow(item: item, l10n: l10n),
          ],
        ],
      ),
    );
  }
}

class _DocumentRow extends StatelessWidget {
  const _DocumentRow({required this.item, required this.l10n});

  final ExpiringItem item;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final licence = item.kind == ExpiringKind.driverLicence;
    final days = item.daysLeft;
    final colour = days != null && days <= 7
        ? FeedbackColors.danger.ink
        : FeedbackColors.warning.ink;
    final vehicleId = licence ? null : item.ownerId;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key('maintenance.document.${item.ownerId}.${item.expiresAt}'),
        onTap: vehicleId == null
            ? null
            : () => Get.toNamed<void>(
                AppRoutes.vehicleDetails,
                arguments: vehicleId,
              ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.s4,
              vertical: AppSpacing.s3,
            ),
            child: Row(
              children: [
                Icon(
                  licence ? Icons.badge_outlined : Icons.description_outlined,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        licence
                            ? l10n.driverLicence
                            : documentLabel(l10n, item.documentType),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        [?item.ownerName, isoDay(item.expiresAt)].join(' · '),
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: AppTextSize.tsm,
                        ),
                      ),
                    ],
                  ),
                ),
                if (days != null)
                  Text(
                    l10n.daysCount(days),
                    style: TextStyle(
                      color: colour,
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
