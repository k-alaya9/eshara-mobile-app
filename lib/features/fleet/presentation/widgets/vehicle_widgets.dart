import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/entities/fleet_vehicle.dart';

StatusColor liveStatusColors(VehicleLiveStatus status) => switch (status) {
  VehicleLiveStatus.moving => VehicleStatusColors.moving,
  VehicleLiveStatus.stopped => VehicleStatusColors.stopped,
  VehicleLiveStatus.idle => VehicleStatusColors.idle,
  VehicleLiveStatus.offline => VehicleStatusColors.offline,
  VehicleLiveStatus.alert => VehicleStatusColors.alert,
  VehicleLiveStatus.stolen => VehicleStatusColors.stolen,
};

String liveStatusLabel(AppLocalizations l10n, VehicleLiveStatus status) =>
    switch (status) {
      VehicleLiveStatus.moving => l10n.statusMoving,
      VehicleLiveStatus.stopped => l10n.statusStopped,
      VehicleLiveStatus.idle => l10n.statusIdle,
      VehicleLiveStatus.offline => l10n.statusOffline,
      VehicleLiveStatus.alert => l10n.statusAlert,
      VehicleLiveStatus.stolen => l10n.statusStolen,
    };

IconData liveStatusIcon(VehicleLiveStatus status) => switch (status) {
  VehicleLiveStatus.moving => Icons.navigation_outlined,
  VehicleLiveStatus.stopped => Icons.crop_square,
  VehicleLiveStatus.idle => Icons.schedule,
  VehicleLiveStatus.offline => Icons.portable_wifi_off,
  VehicleLiveStatus.alert => Icons.warning_amber_rounded,
  VehicleLiveStatus.stolen => Icons.gpp_maybe_outlined,
};

/// «قبل 9 ث», «قبل 3 د», «قبل 2 س», «قبل 4 يوم», counted from [at] to [now].
String agoShort(AppLocalizations l10n, DateTime at, DateTime now) {
  final elapsed = now.difference(at);
  if (elapsed.inSeconds < 60) {
    return l10n.agoSeconds(elapsed.inSeconds < 0 ? 0 : elapsed.inSeconds);
  }
  if (elapsed.inMinutes < 60) {
    return l10n.agoMinutesShort(elapsed.inMinutes);
  }
  if (elapsed.inHours < 24) {
    return l10n.agoHoursShort(elapsed.inHours);
  }
  return l10n.agoDaysShort(elapsed.inDays);
}

/// The speed, or «—» for a vehicle that is offline or never reported one.
String speedText(AppLocalizations l10n, FleetVehicle vehicle, DateTime now) {
  final speed = vehicle.speedKmh;
  if (speed == null || vehicle.statusAt(now) == VehicleLiveStatus.offline) {
    return l10n.noValue;
  }
  return l10n.speedValue(speed.round().toString());
}

/// A status badge (M09): tint background, ink text; stolen is solid red.
class VehicleStatusBadge extends StatelessWidget {
  const VehicleStatusBadge({super.key, required this.status});

  final VehicleLiveStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = liveStatusColors(status);
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.s2_5,
        vertical: AppSpacing.s1,
      ),
      decoration: BoxDecoration(
        color: colors.tint,
        borderRadius: BorderRadius.circular(AppRadius.rmd),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(liveStatusIcon(status), size: 14, color: colors.ink),
          const SizedBox(width: AppSpacing.s1),
          Text(
            liveStatusLabel(AppLocalizations.of(context), status),
            style: TextStyle(
              color: colors.ink,
              fontWeight: FontWeight.w700,
              fontSize: AppTextSize.tsm,
            ),
          ),
        ],
      ),
    );
  }
}

/// The state chips of the map and the list: «الكل» and each state with its count. A tap selects that one state; the
/// filters sheet (S02) can select several, and then each of them shows as selected (S02 rule 3).
class StatusChips extends StatelessWidget {
  const StatusChips({
    super.key,
    required this.counts,
    required this.selected,
    required this.onSelected,
    this.floating = false,
    this.onBrand = false,
  });

  static const states = [
    VehicleLiveStatus.moving,
    VehicleLiveStatus.stopped,
    VehicleLiveStatus.idle,
    VehicleLiveStatus.offline,
    VehicleLiveStatus.alert,
    VehicleLiveStatus.stolen,
  ];

  final Map<VehicleLiveStatus, int> counts;

  /// The chosen states; empty means «الكل».
  final Set<VehicleLiveStatus> selected;

  /// A state was tapped; null for «الكل».
  final ValueChanged<VehicleLiveStatus?> onSelected;

  /// Over the map: a shadow so the chips read on top of the tiles.
  final bool floating;

  /// Inside a brand header: translucent chips, the selected one white.
  final bool onBrand;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final total = counts.values.fold(0, (sum, n) => sum + n);
    Color foreground(bool isSelected) => onBrand
        ? (isSelected ? AppColors.primary : Colors.white)
        : (isSelected ? AppColors.surface : AppColors.text);
    Widget chip(
      String label,
      int count,
      Color? dot,
      bool isSelected,
      VoidCallback onTap,
    ) {
      return Padding(
        padding: const EdgeInsetsDirectional.only(end: AppSpacing.s2),
        child: Semantics(
          button: true,
          selected: isSelected,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.rfull),
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.s4,
              ),
              decoration: BoxDecoration(
                color: onBrand
                    ? (isSelected
                          ? Colors.white
                          : Colors.white.withValues(alpha: .12))
                    : (isSelected ? AppColors.text : AppColors.surface),
                borderRadius: BorderRadius.circular(AppRadius.rfull),
                border: onBrand
                    ? null
                    : Border.all(
                        color: isSelected ? AppColors.text : AppColors.border,
                      ),
                boxShadow: floating
                    ? const [BoxShadow(color: Color(0x14000000), blurRadius: 6)]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (dot != null) ...[
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: dot,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s1_5),
                  ],
                  Text(
                    label,
                    style: TextStyle(
                      color: foreground(isSelected),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s1_5),
                  Text(
                    '$count',
                    style: TextStyle(
                      color: foreground(isSelected),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpacing.s4),
      child: Row(
        children: [
          chip(
            l10n.statusAll,
            total,
            null,
            selected.isEmpty,
            () => onSelected(null),
          ),
          for (final state in states)
            if ((counts[state] ?? 0) > 0 || selected.contains(state))
              chip(
                liveStatusLabel(l10n, state),
                counts[state] ?? 0,
                liveStatusColors(state).solid,
                selected.contains(state),
                () => onSelected(state),
              ),
        ],
      ),
    );
  }
}

/// A vehicle on the map: its state's colour, an arrow turned to the heading when moving, a red halo when stolen,
/// a ring when selected.
class VehicleMarker extends StatelessWidget {
  const VehicleMarker({
    super.key,
    required this.status,
    this.heading,
    this.selected = false,
    this.onTap,
  });

  final VehicleLiveStatus status;
  final double? heading;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = liveStatusColors(status).solid;
    final moving = status == VehicleLiveStatus.moving;
    final halo = status == VehicleLiveStatus.stolen || selected;
    Widget glyph = Icon(
      moving ? Icons.navigation : liveStatusIcon(status),
      size: 16,
      color: Colors.white,
    );
    if (moving && heading != null) {
      glyph = Transform.rotate(angle: heading! * math.pi / 180, child: glyph);
    }
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: halo ? color.withValues(alpha: 0.25) : Colors.transparent,
        ),
        padding: const EdgeInsets.all(5),
        child: Container(
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: const [
              BoxShadow(color: Color(0x33000000), blurRadius: 4),
            ],
          ),
          alignment: Alignment.center,
          child: glyph,
        ),
      ),
    );
  }
}

/// A small metric tile (speed, ignition, last update…).
class MetricTile extends StatelessWidget {
  const MetricTile({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.valueColor,
  });

  final String label;
  final String value;
  final IconData? icon;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s3),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.r2xl),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(AppRadius.rxl),
              ),
              child: Icon(icon, size: 20, color: AppColors.textSecondary),
            ),
            const SizedBox(width: AppSpacing.s2),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: AppTextSize.tsm,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: AppTextSize.tlg,
                    color: valueColor ?? AppColors.text,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
