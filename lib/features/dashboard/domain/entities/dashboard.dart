/// Fleet summary for the home screen. Counts and labels are the gateway's; nothing is derived here.
class DashboardSummary {
  const DashboardSummary({
    required this.period,
    required this.vehiclesByStatus,
    required this.incidentsByStatus,
    required this.mapPoints,
    this.kpis = const DashboardKpis(),
    this.serverNow,
  });

  final String period;
  final DashboardKpis kpis;

  /// Vehicle counts keyed by the backend's live status, upper case (`MOVING`, `STOPPED`, `ONLINE`, `IDLE`, `OFFLINE`,
  /// `ALERT`, `STOLEN`). Each vehicle is counted once.
  final Map<String, int> vehiclesByStatus;

  /// Incident counts keyed by status.
  final Map<String, int> incidentsByStatus;
  final List<DashboardMapPoint> mapPoints;
  final DateTime? serverNow;
}

class DashboardKpis {
  const DashboardKpis({
    this.activeCustomers,
    this.vehiclesTotal,
    this.vehiclesActive,
    this.vehiclesInMaintenance,
    this.devicesConnected,
    this.devicesUnconnected,
    this.openIncidentsTotal,
    this.criticalAlerts,
    this.criticalAlertsPrevious,
    this.overdueInvoices,
  });

  final int? activeCustomers;
  final int? vehiclesTotal;
  final int? vehiclesActive;
  final int? vehiclesInMaintenance;
  final int? devicesConnected;
  final int? devicesUnconnected;
  final int? openIncidentsTotal;
  final int? criticalAlerts;
  final int? criticalAlertsPrevious;
  final int? overdueInvoices;
}

class DashboardMapPoint {
  const DashboardMapPoint({
    required this.vehicleId,
    required this.latitude,
    required this.longitude,
    this.live,
  });

  final String vehicleId;
  final double latitude;
  final double longitude;
  final String? live;
}

class DailyAlertCount {
  const DailyAlertCount({
    required this.date,
    required this.count,
    required this.critical,
  });

  final String date;
  final int count;
  final int critical;
}

class OfflineVehicle {
  const OfflineVehicle({
    required this.vehicleId,
    this.plate,
    this.customerName,
    this.lastSeenAt,
  });

  final String vehicleId;
  final String? plate;
  final String? customerName;
  final DateTime? lastSeenAt;
}

class ExpiringDocument {
  const ExpiringDocument({
    this.vehicleId,
    this.vehiclePlate,
    this.documentType,
    this.number,
    this.expiresAt,
    this.daysLeft,
  });

  final String? vehicleId;
  final String? vehiclePlate;
  final String? documentType;
  final String? number;
  final DateTime? expiresAt;
  final int? daysLeft;
}

/// Counts of `maintenance/summary` → `plans`.
class MaintenancePlanCounts {
  const MaintenancePlanCounts({this.overdue = 0, this.dueSoon = 0});

  final int overdue;
  final int dueSoon;

  int get waiting => overdue + dueSoon;
}

/// One vehicle needing maintenance, as the dashboard reports it. The dashboard shows what is due, not the history.
class MaintenanceDueItem {
  const MaintenanceDueItem({
    this.vehicleId,
    this.vehiclePlate,
    this.vehicleName,
    this.planId,
    this.maintenanceType,
    this.itemName,
    this.status,
    this.dueAt,
    this.remainingKm,
    this.remainingDays,
  });

  final String? vehicleId;
  final String? vehiclePlate;
  final String? vehicleName;
  final String? planId;

  /// The plan's type (`OIL_CHANGE`, `TIRES`, …) when [itemName] is not set.
  final String? maintenanceType;
  final String? itemName;
  final String? status;
  final DateTime? dueAt;
  final double? remainingKm;
  final int? remainingDays;

  /// True when the server marked the item as overdue, or the remaining distance or time is negative.
  bool get isOverdue {
    if (status?.toUpperCase() == 'OVERDUE') {
      return true;
    }
    return (remainingKm ?? 0) < 0 || (remainingDays ?? 0) < 0;
  }
}

/// One entry of the maintenance log from the report service (a cost-backed maintenance record).
class MaintenanceLogEntry {
  const MaintenanceLogEntry({
    required this.id,
    this.vehicleId,
    this.vehiclePlate,
    this.date,
    this.maintenanceType,
    this.workshop,
    this.description,
    this.amount,
    this.currency,
    this.odometerKm,
    this.reference,
  });

  final String id;
  final String? vehicleId;
  final String? vehiclePlate;
  final DateTime? date;
  final String? maintenanceType;
  final String? workshop;
  final String? description;
  final double? amount;
  final String? currency;
  final double? odometerKm;
  final String? reference;
}
