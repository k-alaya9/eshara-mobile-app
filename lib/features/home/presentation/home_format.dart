import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../incidents/domain/entities/incident.dart';
import '../domain/home_snapshot.dart';

/// Display helpers of the home screen. Times and dates use Latin digits, as in the designs.

String _two(int value) => value.toString().padLeft(2, '0');

/// `HH:mm` in local time.
String clockTime(DateTime at) {
  final local = at.toLocal();
  return '${_two(local.hour)}:${_two(local.minute)}';
}

/// `YYYY-MM-DD` in local time, for display. It is wrapped in a left-to-right isolate: after Arabic letters the
/// bidi rules turn the digits into Arabic numbers and the hyphens into neutrals, so a bare «2026-09-20» would read
/// «20-09-2026» in a right-to-left line.
String isoDay(DateTime at) {
  final local = at.toLocal();
  return ltrIsolate('${local.year}-${_two(local.month)}-${_two(local.day)}');
}

/// [text] as a left-to-right run inside any line (U+2066 … U+2069), for dates, plates and codes in Arabic text.
String ltrIsolate(String text) => '\u2066$text\u2069';

/// «منذ 37 د», «منذ 3 س», «منذ 2 يوم».
String since(AppLocalizations l10n, DateTime at, {DateTime? now}) {
  final elapsed = (now ?? DateTime.now()).difference(at);
  if (elapsed.inMinutes < 1) {
    return l10n.agoNow;
  }
  if (elapsed.inMinutes < 60) {
    return l10n.agoMinutes(elapsed.inMinutes);
  }
  if (elapsed.inHours < 24) {
    return l10n.agoHours(elapsed.inHours);
  }
  return l10n.agoDays(elapsed.inDays);
}

/// The time of an alert: `HH:mm` today, «أمس» yesterday, else the date (M07).
String alertTime(AppLocalizations l10n, DateTime at, {DateTime? now}) {
  final local = at.toLocal();
  final today = (now ?? DateTime.now()).toLocal();
  final day = DateTime(local.year, local.month, local.day);
  final todayStart = DateTime(today.year, today.month, today.day);
  if (!day.isBefore(todayStart)) {
    return clockTime(at);
  }
  if (todayStart.difference(day).inDays == 1) {
    return l10n.yesterday;
  }
  return isoDay(at);
}

/// Two initials from a name: «مازن الشامي» → «م ش».
String initialsOf(String? name) {
  final parts = (name ?? '')
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) {
    return '';
  }
  return parts.take(2).map((part) => part.characters.first).join(' ');
}

String incidentStatusLabel(AppLocalizations l10n, String? raw) =>
    switch (IncidentStatus.fromRaw(raw)) {
      IncidentStatus.newIncident => l10n.incidentStatusNew,
      IncidentStatus.acknowledged => l10n.incidentStatusAcknowledged,
      IncidentStatus.inProgress => l10n.incidentStatusInProgress,
      IncidentStatus.actionPending => l10n.incidentStatusActionPending,
      IncidentStatus.escalated => l10n.incidentStatusEscalated,
      IncidentStatus.resolved => l10n.incidentStatusResolved,
      IncidentStatus.closed => l10n.incidentStatusClosed,
      IncidentStatus.falsePositive => l10n.incidentStatusFalsePositive,
      IncidentStatus.unknown => l10n.incidentStatusUnknown,
    };

StatusColor severityColors(String? severity) => switch (severity) {
  'CRITICAL' => SeverityColors.critical,
  'HIGH' => SeverityColors.high,
  'MEDIUM' => SeverityColors.medium,
  _ => SeverityColors.low,
};

String severityLabel(AppLocalizations l10n, String? severity) =>
    switch (severity) {
      'CRITICAL' => l10n.severityCritical,
      'HIGH' => l10n.severityHigh,
      'MEDIUM' => l10n.severityMedium,
      _ => l10n.severityLow,
    };

/// The plan types of FleetService (`maintenanceType`), named as on the web.
String maintenanceLabel(AppLocalizations l10n, String? type) =>
    switch (type?.toUpperCase()) {
      'PREVENTIVE' => l10n.maintenancePreventive,
      'CORRECTIVE' => l10n.maintenanceCorrective,
      'INSPECTION' => l10n.maintenanceInspection,
      'TIRES' => l10n.maintenanceTires,
      'OIL_CHANGE' => l10n.maintenanceOilChange,
      'BODYWORK' => l10n.maintenanceBodywork,
      _ => l10n.maintenanceOther,
    };

/// «متأخرة بـ 620 كم», «باقي 6 يوم»: kilometres when known, else days.
String? maintenanceRemaining(AppLocalizations l10n, HomeAttentionItem item) {
  final km = item.remainingKm;
  if (km != null) {
    final value = km.abs().round().toString();
    return item.overdue || km < 0
        ? l10n.maintenanceOverdueKm(value)
        : l10n.maintenanceDueKm(value);
  }
  final days = item.remainingDays;
  if (days != null) {
    return item.overdue || days < 0
        ? l10n.maintenanceOverdueDays(days.abs())
        : l10n.maintenanceDueDays(days);
  }
  return null;
}

/// Document types the dashboard sends; an unknown type keeps a generic name.
String documentLabel(AppLocalizations l10n, String? type) {
  final value = type?.toUpperCase() ?? '';
  if (value.contains('INSURANCE')) {
    return l10n.documentInsurance;
  }
  if (value.contains('REGISTRATION')) {
    return l10n.documentRegistration;
  }
  if (value.contains('LICENSE') || value.contains('LICENCE')) {
    return l10n.documentLicense;
  }
  return l10n.documentGeneric;
}

extension on String {
  Iterable<String> get characters => runes.map(String.fromCharCode);
}
