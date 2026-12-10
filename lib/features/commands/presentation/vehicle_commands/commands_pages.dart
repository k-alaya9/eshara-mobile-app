import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/state/view_status.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../fleet/domain/entities/fleet_vehicle.dart';
import '../../../fleet/presentation/controllers/fleet_controller.dart';
import '../../../fleet/presentation/widgets/vehicle_widgets.dart';
import '../../../home/presentation/home_format.dart';
import '../../../home/presentation/home_page.dart';
import '../../domain/entities/vehicle_command.dart';
import 'commands_controllers.dart';

class VehicleCommandsBinding extends Bindings {
  @override
  void dependencies() =>
      Get.lazyPut<VehicleCommandsController>(VehicleCommandsController.new);
}

String commandStatusLabel(AppLocalizations l10n, CommandStatus status) =>
    switch (status) {
      CommandStatus.pendingApproval => l10n.cmdPendingApproval,
      CommandStatus.approved => l10n.cmdApproved,
      CommandStatus.queued => l10n.cmdQueued,
      CommandStatus.sent => l10n.cmdSent,
      CommandStatus.acknowledged => l10n.cmdAcknowledged,
      CommandStatus.completed => l10n.cmdCompleted,
      CommandStatus.rejected => l10n.cmdRejected,
      CommandStatus.failed => l10n.cmdFailed,
      CommandStatus.timeout => l10n.cmdTimeout,
      CommandStatus.cancelled || CommandStatus.expired => l10n.cmdCancelled,
      CommandStatus.unknown => l10n.cmdUnknown,
    };

StatusColor commandStatusColors(CommandStatus status) => switch (status) {
  CommandStatus.pendingApproval => CommandStatusColors.pendingApproval,
  CommandStatus.approved => CommandStatusColors.approved,
  CommandStatus.queued => CommandStatusColors.queued,
  CommandStatus.sent => CommandStatusColors.sent,
  CommandStatus.acknowledged ||
  CommandStatus.completed => CommandStatusColors.executed,
  CommandStatus.rejected => CommandStatusColors.rejected,
  CommandStatus.failed => CommandStatusColors.failed,
  CommandStatus.timeout => CommandStatusColors.timeout,
  CommandStatus.cancelled ||
  CommandStatus.expired ||
  CommandStatus.unknown => CommandStatusColors.cancelled,
};

/// «Waiting for the vehicle to stop (62 km/h)» for a safety-critical command that is approved or queued while the
/// vehicle still moves (M20 rule 3). Null otherwise.
String? waitingStopText(
  AppLocalizations l10n,
  VehicleCommand command, {
  required bool safetyCritical,
  required FleetVehicle? vehicle,
  required DateTime now,
}) {
  final speed = vehicle?.speedKmh;
  final waiting =
      command.status == CommandStatus.approved ||
      command.status == CommandStatus.queued;
  if (!waiting ||
      !safetyCritical ||
      speed == null ||
      speed < 5 ||
      vehicle!.statusAt(now) == VehicleLiveStatus.offline) {
    return null;
  }
  return l10n.waitingStop(speed.round().toString());
}

String _stamp(DateTime at) => '${isoDay(at)} ${clockTime(at)}';

FleetController? get _fleet =>
    Get.isRegistered<FleetController>() ? Get.find<FleetController>() : null;

/// M20: the vehicle's command requests. The open one is on top and is followed every few seconds; the earlier ones
/// below. Requesting one opens S06. Technician commands are not offered here (M20 rule 5).
class VehicleCommandsPage extends GetView<VehicleCommandsController> {
  const VehicleCommandsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Obx(() {
      final id = controller.vehicleId ?? '';
      final vehicle = _fleet?.vehicle(id);
      final plate = vehicle?.plate ?? '';
      return Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.commandsTitle),
              if (plate.isNotEmpty)
                Text(
                  plate,
                  style: const TextStyle(
                    color: Color(0xCCFFFFFF),
                    fontSize: AppTextSize.tsm,
                  ),
                ),
            ],
          ),
        ),
        body: _Body(controller: controller, vehicle: vehicle),
        bottomNavigationBar: controller.canRequest
            ? SafeArea(
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSizes.pagePadding,
                    AppSpacing.s2,
                    AppSizes.pagePadding,
                    AppSpacing.s3,
                  ),
                  child: PrimaryButton(
                    key: const Key('commands.request'),
                    label: l10n.requestCommand,
                    icon: Icons.add,
                    onPressed: controller.offline.value
                        ? null
                        : () => unawaited(_request(plate)),
                  ),
                ),
              )
            : null,
      );
    });
  }

  Future<void> _request(String plate) async {
    final id = controller.vehicleId;
    if (id == null) {
      return;
    }
    if (controller.catalogue.isEmpty) {
      await controller.load();
    }
    await showCommandRequestSheet(
      vehicleId: id,
      plate: plate,
      options: commandOptions(
        controller.catalogue,
        sensitiveAllowed: controller.canRequestSensitive,
      ),
      openRequests: [
        for (final command in controller.items)
          if (!command.status.isFinal) command,
      ],
    );
    await controller.load();
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.controller, required this.vehicle});

  final VehicleCommandsController controller;
  final FleetVehicle? vehicle;

  @override
  Widget build(BuildContext context) => Obx(() => _list(context));

  Widget _list(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final status = controller.status.value;
    final items = controller.items;
    if (items.isEmpty &&
        (status == ViewStatus.loading || status == ViewStatus.idle)) {
      return ListView(
        key: const Key('commands.skeleton'),
        padding: const EdgeInsetsDirectional.all(AppSizes.pagePadding),
        children: [
          for (var i = 0; i < 4; i++) ...[
            const SkeletonBox(height: 72, radius: AppRadius.r2xl),
            const SizedBox(height: AppSpacing.s3),
          ],
        ],
      );
    }
    if (items.isEmpty && status == ViewStatus.error) {
      final forbidden = controller.failure.value?.kind == FailureKind.forbidden;
      return Center(
        child: StateView(
          icon: forbidden ? Icons.lock_outline : Icons.error_outline,
          title: forbidden ? l10n.commandsNoAccess : l10n.loginErrorGeneric,
          actions: [
            if (!forbidden)
              OutlinedButton(
                onPressed: () => unawaited(controller.load()),
                child: Text(l10n.retry),
              ),
          ],
        ),
      );
    }
    final now = _fleet?.now.value ?? DateTime.now().toUtc();
    final current = controller.current;
    final previous = controller.previous;
    final synced = controller.lastSync.value;
    Widget row(VehicleCommand command, {bool highlighted = false}) {
      return _CommandRow(
        command: command,
        name: controller.nameOf(command.commandType),
        highlighted: highlighted,
        waiting: waitingStopText(
          l10n,
          command,
          safetyCritical:
              command.safetyCritical == true ||
              controller.typeOf(command.commandType)?.safetyCritical == true,
          vehicle: vehicle,
          now: now,
        ),
        onTap: () => unawaited(
          showCommandDetailsSheet(
            command,
            name: controller.nameOf(command.commandType),
          ),
        ),
      );
    }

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
          if (current != null) ...[
            _SectionTitle(l10n.currentRequest),
            row(current, highlighted: true),
            const SizedBox(height: AppSpacing.s4),
          ],
          if (previous.isNotEmpty) ...[
            _SectionTitle(l10n.previousRequests),
            for (final command in previous) ...[
              row(command),
              const SizedBox(height: AppSpacing.s2),
            ],
          ],
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                vertical: AppSpacing.s8,
              ),
              child: StateView(
                icon: Icons.settings_remote_outlined,
                title: l10n.commandsEmpty,
              ),
            ),
          if (controller.hasMore.value)
            TextButton(
              key: const Key('commands.more'),
              onPressed: () => unawaited(controller.loadMore()),
              child: Text(l10n.loadMore),
            ),
          const SizedBox(height: AppSpacing.s3),
          Text(
            l10n.commandsFooter,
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AppSpacing.s2),
      child: Text(
        text,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class CommandStatusChip extends StatelessWidget {
  const CommandStatusChip({super.key, required this.status});

  final CommandStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = commandStatusColors(status);
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.s3,
        vertical: AppSpacing.s1,
      ),
      decoration: BoxDecoration(
        color: colors.tint,
        borderRadius: BorderRadius.circular(AppRadius.rfull),
      ),
      child: Text(
        commandStatusLabel(AppLocalizations.of(context), status),
        style: TextStyle(
          color: colors.ink,
          fontWeight: FontWeight.w700,
          fontSize: AppTextSize.tsm,
        ),
      ),
    );
  }
}

class _CommandRow extends StatelessWidget {
  const _CommandRow({
    required this.command,
    required this.name,
    required this.highlighted,
    required this.waiting,
    required this.onTap,
  });

  final VehicleCommand command;
  final String name;
  final bool highlighted;
  final String? waiting;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final at = command.createdAt;
    return Material(
      key: Key('commands.row.${command.id}'),
      color: highlighted ? AppColors.primarySoft : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.r2xl),
        side: BorderSide(
          color: highlighted ? AppColors.primary : AppColors.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      at == null ? l10n.noValue : alertTime(l10n, at),
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: AppTextSize.tsm,
                      ),
                    ),
                    if (waiting case final text?)
                      Text(
                        text,
                        key: const Key('commands.waiting'),
                        style: TextStyle(
                          color: FeedbackColors.warning.ink,
                          fontSize: AppTextSize.tsm,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s2),
              CommandStatusChip(status: command.status),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showCommandDetailsSheet(
  VehicleCommand command, {
  required String name,
}) {
  return Get.bottomSheet<void>(
    _CommandDetailsSheet(command: command, name: name),
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadius.rsheet),
      ),
    ),
  );
}

class _CommandDetailsSheet extends StatelessWidget {
  const _CommandDetailsSheet({required this.command, required this.name});

  final VehicleCommand command;
  final String name;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final stamps = <String, DateTime?>{
      l10n.commandRequestedAt: command.createdAt,
      l10n.commandQueuedAt: command.queuedAt,
      l10n.commandSentAt: command.sentAt,
      l10n.commandAckAt: command.acknowledgedAt,
      l10n.commandFinishedAt: command.finishedAt,
    };
    final result = [
      ?command.resultCode,
      ?command.resultDetail,
    ].where((part) => part.trim().isNotEmpty).join(' · ');
    final reason = command.reason?.trim() ?? '';
    return SafeArea(
      child: _SheetBody(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: AppTextSize.txl,
                  ),
                ),
              ),
              CommandStatusChip(status: command.status),
            ],
          ),
          const SizedBox(height: AppSpacing.s3),
          for (final entry in stamps.entries)
            if (entry.value case final at?)
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  vertical: AppSpacing.s1,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        entry.key,
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    ),
                    Text(_stamp(at)),
                  ],
                ),
              ),
          if (reason.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s3),
            Text(l10n.commandReasonShown(reason)),
          ],
          if (result.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s3),
            Text(
              l10n.commandResult,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            Text(result, key: const Key('commands.result')),
          ],
          const SizedBox(height: AppSpacing.s4),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(AppSizes.button),
            ),
            onPressed: Get.back<void>,
            child: Text(l10n.back),
          ),
        ],
      ),
    );
  }
}

/// S06. Returns the request the server accepted, or null.
Future<VehicleCommand?> showCommandRequestSheet({
  required String vehicleId,
  required String plate,
  required List<CommandType> options,
  List<VehicleCommand> openRequests = const [],
  CommandRequestController? controller,
}) async {
  final sheet =
      controller ??
      CommandRequestController(
        vehicleId: vehicleId,
        plate: plate,
        options: options,
        openRequests: openRequests,
      );
  await Get.bottomSheet<void>(
    CommandRequestSheet(controller: sheet),
    isScrollControlled: true,
    isDismissible: false,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadius.rsheet),
      ),
    ),
  );
  final sent = sheet.sent.value;
  sheet.onClose();
  return sent;
}

class CommandRequestSheet extends StatelessWidget {
  const CommandRequestSheet({super.key, required this.controller});

  final CommandRequestController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Obx(() {
          if (controller.sent.value != null) {
            return _SheetBody(
              children: [
                InlineMessage(
                  key: const Key('command.sent'),
                  text: l10n.commandSent,
                  tone: MessageTone.success,
                ),
                const SizedBox(height: AppSpacing.s4),
                PrimaryButton(
                  key: const Key('command.done'),
                  label: l10n.back,
                  onPressed: Get.back<void>,
                ),
              ],
            );
          }
          if (controller.options.isEmpty) {
            return _SheetBody(
              children: [
                StateView(
                  icon: Icons.settings_remote_outlined,
                  title: l10n.noCommandsAvailable,
                ),
                const SizedBox(height: AppSpacing.s4),
                OutlinedButton(
                  onPressed: Get.back<void>,
                  child: Text(l10n.back),
                ),
              ],
            );
          }
          final step = controller.step.value;
          final working = controller.busy.value || controller.checking.value;
          final issue = controller.issue.value;
          final total = controller.totalSteps;
          return _SheetBody(
            children: [
              Text(
                total > 1
                    ? l10n.commandStep(step, total, controller.plate)
                    : l10n.commandFor(controller.plate),
                style: TextStyle(color: AppColors.textMuted),
              ),
              const SizedBox(height: AppSpacing.s2),
              ...switch (step) {
                1 => _chooseStep(l10n),
                2 => _reasonStep(l10n),
                _ => _passwordStep(l10n, working),
              },
              if (_issueText(l10n, issue) case final text?) ...[
                const SizedBox(height: AppSpacing.s3),
                InlineMessage(
                  key: const Key('command.issue'),
                  text: text,
                  tone:
                      issue == CommandIssue.offline ||
                          issue == CommandIssue.uncertain
                      ? MessageTone.warning
                      : MessageTone.danger,
                ),
                if (issue == CommandIssue.locked)
                  TextButton.icon(
                    icon: const Icon(Icons.phone),
                    label: Text(l10n.callMonitoringButton),
                    onPressed: () => unawaited(showMonitoringSheet(context)),
                  ),
              ],
              const SizedBox(height: AppSpacing.s4),
              if (issue == CommandIssue.uncertain)
                ..._uncertainActions(l10n, working)
              else
                _actions(l10n, working, issue),
            ],
          );
        }),
      ),
    );
  }

  Widget _actions(AppLocalizations l10n, bool working, CommandIssue? issue) {
    final type = controller.selected.value;
    final blocked =
        type == null ||
        controller.openFor(type) != null ||
        issue == CommandIssue.locked;
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(AppSizes.button),
            ),
            onPressed: working
                ? null
                : () {
                    if (!controller.back()) {
                      Get.back<void>();
                    }
                  },
            child: Text(controller.step.value == 1 ? l10n.cancel : l10n.back),
          ),
        ),
        const SizedBox(width: AppSpacing.s3),
        Expanded(
          child: PrimaryButton(
            key: const Key('command.next'),
            label: working
                ? l10n.pleaseWait
                : controller.sendsNext
                ? l10n.sendRequest
                : l10n.nextButton,
            loading: working,
            onPressed: blocked || working
                ? null
                : () => unawaited(controller.next()),
          ),
        ),
      ],
    );
  }

  List<Widget> _uncertainActions(AppLocalizations l10n, bool working) => [
    PrimaryButton(
      key: const Key('command.resend'),
      label: working ? l10n.pleaseWait : l10n.resendSame,
      loading: working,
      onPressed: working ? null : () => unawaited(controller.resend()),
    ),
    const SizedBox(height: AppSpacing.s2),
    OutlinedButton(
      key: const Key('command.discard'),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(AppSizes.button),
      ),
      onPressed: working
          ? null
          : () {
              controller.discard();
              Get.back<void>();
            },
      child: Text(l10n.discardRequest),
    ),
  ];

  List<Widget> _chooseStep(AppLocalizations l10n) {
    final selected = controller.selected.value;
    return [
      Text(
        l10n.chooseCommand,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: AppTextSize.txl,
        ),
      ),
      const SizedBox(height: AppSpacing.s2),
      for (final type in controller.options) ...[
        _CommandOption(
          type: type,
          selected: identical(type, selected),
          blocked: controller.openFor(type) != null,
          onTap: () => controller.choose(type),
        ),
        const SizedBox(height: AppSpacing.s2),
      ],
    ];
  }

  List<Widget> _reasonStep(AppLocalizations l10n) {
    final type = controller.selected.value!;
    final vehicle = _fleet?.vehicle(controller.vehicleId);
    final now = _fleet?.now.value ?? DateTime.now().toUtc();
    final speed = vehicle?.speedKmh;
    final moving =
        speed != null &&
        speed >= 5 &&
        vehicle!.statusAt(now) != VehicleLiveStatus.offline;
    final critical = type.safetyCritical == true;
    return [
      Text(
        l10n.reasonAndWarnings,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: AppTextSize.txl,
        ),
      ),
      Text(
        type.name ?? type.code,
        style: TextStyle(color: AppColors.textMuted),
      ),
      if (moving && critical) ...[
        const SizedBox(height: AppSpacing.s3),
        InlineMessage(
          key: const Key('command.moving'),
          text: l10n.movingWarning,
          tone: MessageTone.warning,
        ),
      ],
      if (type.requiresApproval == true) ...[
        const SizedBox(height: AppSpacing.s3),
        InlineMessage(text: l10n.approvalWarning, tone: MessageTone.info),
      ],
      const SizedBox(height: AppSpacing.s3),
      Row(
        children: [
          Expanded(
            child: MetricTile(
              label: l10n.speedNow,
              value: vehicle == null
                  ? l10n.noValue
                  : speedText(l10n, vehicle, now),
            ),
          ),
          const SizedBox(width: AppSpacing.s2),
          Expanded(
            child: MetricTile(
              label: l10n.executionLabel,
              value: critical ? l10n.whenSpeedBelow : l10n.immediately,
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.s3),
      LabeledField(
        label: l10n.reasonLabel,
        child: TextField(
          key: const Key('command.reason'),
          controller: controller.reason,
          maxLength: CommandRequestController.maxReason,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: l10n.reasonHint,
            errorText: controller.reasonInvalid.value
                ? l10n.reasonLength
                : null,
          ),
        ),
      ),
    ];
  }

  List<Widget> _passwordStep(AppLocalizations l10n, bool working) {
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
          key: const Key('command.password'),
          controller: controller.password,
          obscureText: true,
          enabled: !working && controller.issue.value != CommandIssue.locked,
          autofillHints: const [AutofillHints.password],
        ),
      ),
    ];
  }

  String? _issueText(AppLocalizations l10n, CommandIssue? issue) =>
      switch (issue) {
        CommandIssue.wrongPassword =>
          controller.attemptsLeft.value < CommandRequestController.maxAttempts
              ? l10n.wrongPasswordLeft(controller.attemptsLeft.value)
              : l10n.passwordRequired,
        CommandIssue.locked => l10n.reauthLocked,
        CommandIssue.checkFailed => l10n.reauthFailed,
        CommandIssue.offline => l10n.commandNeedsConnection,
        CommandIssue.notAllowed => l10n.commandNotAllowed,
        CommandIssue.notSupported => l10n.commandNotSupported,
        CommandIssue.recentSignIn => l10n.commandRecentSignIn,
        CommandIssue.uncertain => l10n.commandUncertain,
        CommandIssue.refused =>
          controller.serverMessage.value ?? l10n.loginErrorGeneric,
        CommandIssue.generic => l10n.loginErrorGeneric,
        null => null,
      };
}

class _CommandOption extends StatelessWidget {
  const _CommandOption({
    required this.type,
    required this.selected,
    required this.blocked,
    required this.onTap,
  });

  final CommandType type;
  final bool selected;
  final bool blocked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tags = [
      if (needsReauth(type)) l10n.tagSensitive,
      type.requiresApproval == true ? l10n.tagApproval : l10n.tagNoApproval,
      type.safetyCritical == true ? l10n.tagWhenStopped : l10n.tagImmediate,
    ];
    return Material(
      key: Key('command.option.${type.code}'),
      color: selected ? AppColors.primarySoft : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.r2xl),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
          width: selected ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: blocked ? null : onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.all(AppSpacing.s3),
          child: Row(
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: blocked
                    ? AppColors.textDisabled
                    : selected
                    ? AppColors.primary
                    : AppColors.textMuted,
              ),
              const SizedBox(width: AppSpacing.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      type.name ?? type.code,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: blocked ? AppColors.textDisabled : null,
                      ),
                    ),
                    if (type.description case final text?
                        when text.trim().isNotEmpty)
                      Text(
                        text,
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: AppTextSize.tsm,
                        ),
                      ),
                    const SizedBox(height: AppSpacing.s1),
                    if (blocked)
                      Text(
                        l10n.openRequestExists,
                        style: TextStyle(
                          color: FeedbackColors.warning.ink,
                          fontSize: AppTextSize.tsm,
                        ),
                      )
                    else
                      Wrap(
                        spacing: AppSpacing.s1,
                        runSpacing: AppSpacing.s1,
                        children: [
                          for (final tag in tags)
                            Container(
                              padding: const EdgeInsetsDirectional.symmetric(
                                horizontal: AppSpacing.s2,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceMuted,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.rfull,
                                ),
                              ),
                              child: Text(
                                tag,
                                style: TextStyle(
                                  fontSize: AppTextSize.txs,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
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
