/// The plan states of the fleet service (contract §8.7): `OVERDUE`, `DUE_SOON`, `OK`. M21's tabs are the same three.
enum MaintenanceStage {
  overdue,
  due,
  upcoming;

  static MaintenanceStage fromRaw(String? raw) => switch (raw?.toUpperCase()) {
    'OVERDUE' => overdue,
    'DUE_SOON' => due,
    _ => upcoming,
  };

  String get raw => switch (this) {
    overdue => 'OVERDUE',
    due => 'DUE_SOON',
    upcoming => 'OK',
  };
}

/// The vehicle a plan belongs to, as M21 names it.
class MaintenanceVehicleRef {
  const MaintenanceVehicleRef({
    required this.id,
    required this.plate,
    this.name,
  });

  final String id;
  final String plate;
  final String? name;
}

/// One active maintenance plan of one vehicle, with the server's `due` block. Nothing here is decided on the phone:
/// [stage] is the server's status; [progress] and [byKm] are the web's W35 reading of the same numbers.
class MaintenanceCard {
  const MaintenanceCard({
    required this.vehicle,
    required this.planId,
    required this.stage,
    this.name,
    this.maintenanceType,
    this.remainingKm,
    this.remainingDays,
    this.nextDueKm,
    this.nextDueDate,
    this.intervalKm,
    this.intervalDays,
  });

  final MaintenanceVehicleRef vehicle;
  final String planId;
  final MaintenanceStage stage;
  final String? name;

  /// `OIL_CHANGE`, `TIRES`, … for a plan without a name.
  final String? maintenanceType;
  final double? remainingKm;
  final int? remainingDays;
  final double? nextDueKm;
  final DateTime? nextDueDate;
  final double? intervalKm;
  final int? intervalDays;

  double? get _kmUsed =>
      intervalKm != null && intervalKm! > 0 && remainingKm != null
      ? 1 - remainingKm! / intervalKm!
      : null;

  double? get _daysUsed =>
      intervalDays != null && intervalDays! > 0 && remainingDays != null
      ? 1 - remainingDays! / intervalDays!
      : null;

  /// How much of the interval is used: 0 just after the service, 1 at the due point, above 1 when overdue. The
  /// condition closest to due wins (W35).
  double get progress {
    final used = [?_kmUsed, ?_daysUsed];
    if (used.isEmpty) {
      return stage == MaintenanceStage.overdue
          ? 1
          : stage == MaintenanceStage.due
          ? 0.9
          : 0;
    }
    final most = used.reduce((a, b) => a > b ? a : b);
    return most < 0 ? 0 : most;
  }

  /// The distance is the closer condition (or the only one).
  bool get byKm {
    if (remainingKm == null) {
      return false;
    }
    final days = _daysUsed;
    return days == null || (_kmUsed ?? 0) >= days;
  }
}

enum ExpiringKind { vehicleDocument, driverLicence }

/// A vehicle document or a driver licence that runs out within the window.
class ExpiringItem {
  const ExpiringItem({
    required this.kind,
    required this.expiresAt,
    this.ownerId,
    this.ownerName,
    this.documentType,
    this.number,
    this.daysLeft,
  });

  final ExpiringKind kind;
  final DateTime expiresAt;

  /// The vehicle id for a vehicle document, the driver id for a licence.
  final String? ownerId;

  /// The plate, or the driver's name.
  final String? ownerName;

  /// `INSURANCE`, `REGISTRATION`, … for a vehicle document.
  final String? documentType;
  final String? number;
  final int? daysLeft;
}

/// Maintenance reminders of the user's company (M21). Read only: plans are created and completed on the web.
abstract interface class MaintenanceRepository {
  /// The active plans of one vehicle (`GET …/vehicles/{id}/maintenance-plans`).
  Future<List<MaintenanceCard>> plansOf(MaintenanceVehicleRef vehicle);

  /// Vehicle documents that expire within [withinDays] (`dashboard/documents`).
  Future<List<ExpiringItem>> expiringVehicleDocuments({
    int withinDays = 30,
    int limit = 50,
  });

  /// Driver licences that expire between [today] and [withinDays] later (`drivers` → `licenseExpiry`).
  Future<List<ExpiringItem>> expiringDriverLicences({
    required DateTime today,
    int withinDays = 30,
  });
}
