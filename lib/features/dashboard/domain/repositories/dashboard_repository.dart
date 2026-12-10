import '../../../../core/network/json_reader.dart';
import '../entities/dashboard.dart';

/// Dashboard and maintenance data. The dashboard service scopes results to the caller's tenant on its own.
abstract interface class DashboardRepository {
  /// [period] is `today`, `7d` or `30d`. Any other value is refused before the request is sent.
  Future<DashboardSummary> getSummary({String period = 'today'});

  Future<List<DailyAlertCount>> getAlertsPerDay();

  Future<List<OfflineVehicle>> getOfflineVehicles({int limit = 10});

  /// Maintenance that is due or overdue. Empty on the demo data, so the item shape is read defensively.
  Future<List<MaintenanceDueItem>> getMaintenanceDue({int limit = 10});

  /// How many maintenance plans are overdue or due soon (`maintenance/summary` → `plans`).
  Future<MaintenancePlanCounts> getMaintenancePlanCounts();

  /// The overdue and due-soon plans of the first [vehicleLimit] vehicles, the most overdue first. No endpoint lists
  /// plans across vehicles, so this reads each vehicle's plans (the web does the same). Call it only when
  /// [getMaintenancePlanCounts] says something is waiting.
  Future<List<MaintenanceDueItem>> getDuePlans({
    int vehicleLimit = 50,
    int limit = 5,
  });

  Future<List<ExpiringDocument>> getExpiringDocuments({
    int withinDays = 30,
    int limit = 10,
  });

  /// The maintenance log from the report service. [from] and [to] are days (`YYYY-MM-DD`); a report covers at most
  /// 366 days and a page at most 100.
  Future<PageResult<MaintenanceLogEntry>> getMaintenanceLog({
    required String from,
    required String to,
    int page = 0,
    int size = 25,
  });
}
