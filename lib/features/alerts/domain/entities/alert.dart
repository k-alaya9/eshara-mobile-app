/// Status of an alert occurrence. Raw values are kept on [AlertOccurrence.statusRaw]: the contract shows `OPEN`,
/// `CLEARED` and `RESOLVED`, and the backend may add more.
enum AlertStatus {
  open,
  cleared,
  resolved,
  unknown;

  static AlertStatus fromRaw(String? raw) => switch (raw?.toUpperCase()) {
    'OPEN' => open,
    'CLEARED' => cleared,
    'RESOLVED' => resolved,
    _ => unknown,
  };
}

/// One detected alert. [severity] is the backend's own label, kept as sent: the contract does not list the values,
/// so the app does not map them to an enum.
class AlertOccurrence {
  const AlertOccurrence({
    required this.id,
    required this.code,
    required this.status,
    this.statusRaw,
    this.severity,
    this.vehicleId,
    this.driverId,
    this.companyId,
    this.detectedAt,
    this.lastDetectedAt,
    this.occurrenceCount = 1,
    this.incidentId,
    this.latitude,
    this.longitude,
    this.speedKmh,
    this.measuredValue,
    this.acknowledgedAt,
    this.resolution,
    this.message,
  });

  final String id;

  /// The alert type code (for example `SPEEDING`).
  final String code;
  final AlertStatus status;
  final String? statusRaw;
  final String? severity;
  final String? vehicleId;

  /// The driver assigned when the alert was raised.
  final String? driverId;
  final String? companyId;
  final DateTime? detectedAt;
  final DateTime? lastDetectedAt;

  /// How many times the same condition was detected while this alert stayed open.
  final int occurrenceCount;
  final String? incidentId;
  final double? latitude;
  final double? longitude;
  final double? speedKmh;
  final double? measuredValue;
  final DateTime? acknowledgedAt;
  final String? resolution;
  final String? message;

  bool get isAcknowledged => acknowledgedAt != null;
  bool get hasIncident => incidentId != null;
}

/// An alert type from the alert engine's catalogue.
class AlertType {
  const AlertType({
    required this.id,
    required this.code,
    this.name,
    this.status,
  });

  final String id;
  final String code;
  final String? name;
  final String? status;
}

/// The filters of the alert list. [page] is zero-based.
class AlertQuery {
  const AlertQuery({
    this.alertCode,
    this.status,
    this.severity,
    this.vehicleId,
    this.fleetId,
    this.companyId,
    this.hasIncident,
    this.from,
    this.to,
    this.page = 0,
    this.size = 20,
  });

  final String? alertCode;

  /// The backend's status value (`OPEN`, `CLEARED`, `RESOLVED`).
  final String? status;
  final String? severity;
  final String? vehicleId;
  final String? fleetId;
  final String? companyId;
  final bool? hasIncident;

  /// A day or an ISO-8601 instant.
  final String? from;
  final String? to;
  final int page;
  final int size;

  AlertQuery copyWith({
    String? alertCode,
    String? status,
    String? severity,
    String? vehicleId,
    String? fleetId,
    String? companyId,
    bool? hasIncident,
    String? from,
    String? to,
    int? page,
    int? size,
  }) {
    return AlertQuery(
      alertCode: alertCode ?? this.alertCode,
      status: status ?? this.status,
      severity: severity ?? this.severity,
      vehicleId: vehicleId ?? this.vehicleId,
      fleetId: fleetId ?? this.fleetId,
      companyId: companyId ?? this.companyId,
      hasIncident: hasIncident ?? this.hasIncident,
      from: from ?? this.from,
      to: to ?? this.to,
      page: page ?? this.page,
      size: size ?? this.size,
    );
  }
}
