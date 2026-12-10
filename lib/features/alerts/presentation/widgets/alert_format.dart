import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../home/presentation/home_format.dart';
import '../../domain/entities/alert.dart';

/// The alert's state for the user (M14): new, acknowledged, in an incident, resolved, or cleared. The contract keeps
/// `CLEARED` apart from `RESOLVED`: the condition stopped by itself and nobody has handled it (§8.1).
enum AlertDisplayStatus { fresh, acknowledged, incident, resolved, cleared }

AlertDisplayStatus alertDisplayStatus(AlertOccurrence alert) {
  if (alert.status == AlertStatus.resolved) {
    return AlertDisplayStatus.resolved;
  }
  if (alert.hasIncident) {
    return AlertDisplayStatus.incident;
  }
  if (alert.status == AlertStatus.cleared) {
    return AlertDisplayStatus.cleared;
  }
  if (alert.isAcknowledged) {
    return AlertDisplayStatus.acknowledged;
  }
  return AlertDisplayStatus.fresh;
}

String alertStatusLabel(AppLocalizations l10n, AlertOccurrence alert) =>
    switch (alertDisplayStatus(alert)) {
      AlertDisplayStatus.fresh => l10n.alertStatusNew,
      AlertDisplayStatus.acknowledged => l10n.alertStatusAcknowledged,
      AlertDisplayStatus.incident => l10n.alertStatusIncident,
      AlertDisplayStatus.resolved => l10n.alertStatusResolved,
      AlertDisplayStatus.cleared => l10n.alertStatusCleared,
    };

/// The type's name from the catalogue, with the measured speed for a speeding alert («تجاوز السرعة 118 كم/س»).
String alertTitle(
  AppLocalizations l10n,
  AlertOccurrence alert,
  Map<String, String> typeNames,
) {
  final name = typeNames[alert.code] ?? alert.message ?? alert.code;
  final value = alert.measuredValue ?? alert.speedKmh;
  if (alert.code.toUpperCase().contains('SPEED') && value != null) {
    return '$name ${l10n.speedValue(value.round().toString())}';
  }
  return name;
}

IconData alertIcon(String code) {
  final value = code.toUpperCase();
  if (value.contains('GEOFENCE') || value.contains('ZONE')) {
    return Icons.hexagon_outlined;
  }
  if (value.contains('SPEED')) {
    return Icons.speed;
  }
  if (value.contains('BATTERY') || value.contains('POWER')) {
    return Icons.battery_alert_outlined;
  }
  if (value.contains('IDLE')) {
    return Icons.schedule;
  }
  if (value.contains('TAMPER') || value.contains('JAM')) {
    return Icons.build_outlined;
  }
  return Icons.warning_amber_rounded;
}

/// A severity badge: tint and ink of the severity, critical in solid red.
class SeverityBadge extends StatelessWidget {
  const SeverityBadge({super.key, required this.severity});

  final String? severity;

  @override
  Widget build(BuildContext context) {
    final colors = severityColors(severity?.toUpperCase());
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.s1_5,
        vertical: 1,
      ),
      decoration: BoxDecoration(
        color: colors.tint,
        borderRadius: BorderRadius.circular(AppRadius.rsm),
      ),
      child: Text(
        severityLabel(AppLocalizations.of(context), severity?.toUpperCase()),
        style: TextStyle(
          color: colors.ink,
          fontWeight: FontWeight.w700,
          fontSize: AppTextSize.txs,
        ),
      ),
    );
  }
}

/// «اليوم», «أمس» or the date of an alert's day, in local time.
String dayLabel(AppLocalizations l10n, DateTime at, DateTime now) {
  final local = at.toLocal();
  final today = now.toLocal();
  final day = DateTime(local.year, local.month, local.day);
  final todayStart = DateTime(today.year, today.month, today.day);
  final days = todayStart.difference(day).inDays;
  if (days <= 0) {
    return l10n.today;
  }
  if (days == 1) {
    return l10n.yesterday;
  }
  return isoDay(at);
}
