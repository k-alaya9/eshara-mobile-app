import '../../fleet/domain/entities/fleet_vehicle.dart';

export '../../fleet/domain/entities/fleet_vehicle.dart' show VehicleLiveStatus;

/// The theft / open incident strip (M07). Shown only when an incident is open.
class HomeIncidentBanner {
  const HomeIncidentBanner({
    required this.incidentId,
    required this.theft,
    this.vehicleId,
    this.statusRaw,
    this.vehiclePlate,
    this.vehicleName,
    this.detectedAt,
  });

  factory HomeIncidentBanner.fromJson(Map<String, dynamic> json) {
    return HomeIncidentBanner(
      incidentId: json['incidentId'] as String,
      theft: json['theft'] as bool? ?? false,
      vehicleId: json['vehicleId'] as String?,
      statusRaw: json['statusRaw'] as String?,
      vehiclePlate: json['vehiclePlate'] as String?,
      vehicleName: json['vehicleName'] as String?,
      detectedAt: _date(json['detectedAt']),
    );
  }

  final String incidentId;

  /// The incident type is a theft: the strip reads «theft mode active».
  final bool theft;
  final String? vehicleId;
  final String? statusRaw;
  final String? vehiclePlate;
  final String? vehicleName;
  final DateTime? detectedAt;

  Map<String, dynamic> toJson() => {
    'incidentId': incidentId,
    'theft': theft,
    'vehicleId': vehicleId,
    'statusRaw': statusRaw,
    'vehiclePlate': vehiclePlate,
    'vehicleName': vehicleName,
    'detectedAt': detectedAt?.toIso8601String(),
  };
}

/// One of the latest important alerts (severity medium or higher).
class HomeAlertItem {
  const HomeAlertItem({
    required this.id,
    required this.code,
    this.typeName,
    this.severity,
    this.vehiclePlate,
    this.detectedAt,
  });

  factory HomeAlertItem.fromJson(Map<String, dynamic> json) {
    return HomeAlertItem(
      id: json['id'] as String,
      code: json['code'] as String,
      typeName: json['typeName'] as String?,
      severity: json['severity'] as String?,
      vehiclePlate: json['vehiclePlate'] as String?,
      detectedAt: _date(json['detectedAt']),
    );
  }

  final String id;
  final String code;

  /// The name from the alert type catalogue, when it has one.
  final String? typeName;
  final String? severity;
  final String? vehiclePlate;
  final DateTime? detectedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'typeName': typeName,
    'severity': severity,
    'vehiclePlate': vehiclePlate,
    'detectedAt': detectedAt?.toIso8601String(),
  };
}

enum AttentionKind { maintenance, document }

/// An item of «needs attention»: overdue or due-soon maintenance, or a document expiring within 30 days.
class HomeAttentionItem {
  const HomeAttentionItem({
    required this.kind,
    this.vehicleId,
    this.vehiclePlate,
    this.vehicleName,
    this.maintenanceType,
    this.itemName,
    this.overdue = false,
    this.remainingKm,
    this.remainingDays,
    this.documentType,
    this.expiresAt,
  });

  factory HomeAttentionItem.fromJson(Map<String, dynamic> json) {
    return HomeAttentionItem(
      kind: AttentionKind.values.byName(json['kind'] as String),
      vehicleId: json['vehicleId'] as String?,
      vehiclePlate: json['vehiclePlate'] as String?,
      vehicleName: json['vehicleName'] as String?,
      maintenanceType: json['maintenanceType'] as String?,
      itemName: json['itemName'] as String?,
      overdue: json['overdue'] as bool? ?? false,
      remainingKm: (json['remainingKm'] as num?)?.toDouble(),
      remainingDays: json['remainingDays'] as int?,
      documentType: json['documentType'] as String?,
      expiresAt: _date(json['expiresAt']),
    );
  }

  final AttentionKind kind;
  final String? vehicleId;
  final String? vehiclePlate;
  final String? vehicleName;
  final String? maintenanceType;
  final String? itemName;
  final bool overdue;
  final double? remainingKm;

  /// Days left (negative when overdue) for maintenance; days until expiry for a document.
  final int? remainingDays;
  final String? documentType;
  final DateTime? expiresAt;

  /// Sort key: the closest to due first (M07: «الأقرب أولاً»).
  double get urgency {
    if (kind == AttentionKind.document) {
      return (remainingDays ?? 30).toDouble();
    }
    if (overdue) {
      return -1000 + (remainingDays ?? 0).toDouble();
    }
    return (remainingDays ?? 15).toDouble();
  }

  Map<String, dynamic> toJson() => {
    'kind': kind.name,
    'vehicleId': vehicleId,
    'vehiclePlate': vehiclePlate,
    'vehicleName': vehicleName,
    'maintenanceType': maintenanceType,
    'itemName': itemName,
    'overdue': overdue,
    'remainingKm': remainingKm,
    'remainingDays': remainingDays,
    'documentType': documentType,
    'expiresAt': expiresAt?.toIso8601String(),
  };
}

/// Everything the home screen shows, in one value that can be cached and shown offline.
class HomeSnapshot {
  const HomeSnapshot({
    this.firstName,
    this.companyName,
    this.counts = const {},
    this.banner,
    this.alerts = const [],
    this.attention = const [],
    this.openAlerts = 0,
    this.openIncidents = 0,
    this.overdueMaintenance = 0,
  });

  factory HomeSnapshot.fromJson(Map<String, dynamic> json) {
    final counts = json['counts'] as Map<String, dynamic>? ?? const {};
    final banner = json['banner'];
    return HomeSnapshot(
      firstName: json['firstName'] as String?,
      companyName: json['companyName'] as String?,
      counts: {
        for (final entry in counts.entries)
          VehicleLiveStatus.values.byName(entry.key): entry.value as int,
      },
      banner: banner is Map<String, dynamic>
          ? HomeIncidentBanner.fromJson(banner)
          : null,
      alerts: [
        for (final item in json['alerts'] as List? ?? const [])
          HomeAlertItem.fromJson(item as Map<String, dynamic>),
      ],
      attention: [
        for (final item in json['attention'] as List? ?? const [])
          HomeAttentionItem.fromJson(item as Map<String, dynamic>),
      ],
      openAlerts: json['openAlerts'] as int? ?? 0,
      openIncidents: json['openIncidents'] as int? ?? 0,
      overdueMaintenance: json['overdueMaintenance'] as int? ?? 0,
    );
  }

  final String? firstName;
  final String? companyName;
  final Map<VehicleLiveStatus, int> counts;
  final HomeIncidentBanner? banner;

  /// Up to five, newest first.
  final List<HomeAlertItem> alerts;

  /// Up to five, closest to due first.
  final List<HomeAttentionItem> attention;

  /// Open alerts in total (the alerts tab badge).
  final int openAlerts;
  final int openIncidents;
  final int overdueMaintenance;

  int count(VehicleLiveStatus status) => counts[status] ?? 0;

  /// Every vehicle, each counted once.
  int get totalVehicles => counts.values.fold(0, (sum, n) => sum + n);

  /// Nothing to act on: the two lists give way to «all clear».
  bool get allClear => alerts.isEmpty && attention.isEmpty;

  Map<String, dynamic> toJson() => {
    'firstName': firstName,
    'companyName': companyName,
    'counts': {for (final e in counts.entries) e.key.name: e.value},
    'banner': banner?.toJson(),
    'alerts': [for (final a in alerts) a.toJson()],
    'attention': [for (final a in attention) a.toJson()],
    'openAlerts': openAlerts,
    'openIncidents': openIncidents,
    'overdueMaintenance': overdueMaintenance,
  };
}

DateTime? _date(Object? value) =>
    value is String ? DateTime.tryParse(value)?.toUtc() : null;
