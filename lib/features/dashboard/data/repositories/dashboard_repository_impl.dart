import '../../../../core/errors/app_failure.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json_reader.dart';
import '../../domain/entities/dashboard.dart';
import '../../domain/repositories/dashboard_repository.dart';

/// Dashboard and maintenance reads. Each method is one endpoint; the mapping follows the shapes the web client
/// verified against the gateway, and reads them by key only.
class DashboardRepositoryImpl implements DashboardRepository {
  DashboardRepositoryImpl({required this.api});

  final ApiClient api;

  static const _allowedPeriods = {'today', '7d', '30d'};

  @override
  Future<DashboardSummary> getSummary({String period = 'today'}) async {
    if (!_allowedPeriods.contains(period)) {
      throw AppFailure(
        kind: FailureKind.validation,
        message: 'The period must be today, 7d or 30d.',
        fields: {'period': period},
      );
    }
    final body = JsonReader.asObject(
      await api.get(ApiEndpoints.dashboardSummary, query: {'period': period}),
      context: 'dashboard summary',
    );
    return summaryFromJson(body, period: period);
  }

  /// Reads a summary body. Shared with the realtime `dashboard.summary` frame, whose `summary` is the same body.
  static DashboardSummary summaryFromJson(
    JsonMap body, {
    String period = 'today',
  }) {
    final kpis =
        JsonReader.optionalObject(body, 'kpis') ?? const <String, dynamic>{};
    final customers = JsonReader.optionalObject(kpis, 'customers');
    final vehicles = JsonReader.optionalObject(kpis, 'vehicles');
    final devices = JsonReader.optionalObject(kpis, 'devices');
    final incidents = JsonReader.optionalObject(kpis, 'openIncidents');
    final alerts = JsonReader.optionalObject(kpis, 'criticalAlerts');
    final invoices = JsonReader.optionalObject(kpis, 'overdueInvoices');
    return DashboardSummary(
      period: JsonReader.string(body, 'period') ?? period,
      kpis: DashboardKpis(
        activeCustomers: customers == null
            ? null
            : JsonReader.integer(customers, 'active'),
        vehiclesTotal: vehicles == null
            ? null
            : JsonReader.integer(vehicles, 'total'),
        vehiclesActive: vehicles == null
            ? null
            : JsonReader.integer(vehicles, 'active'),
        vehiclesInMaintenance: vehicles == null
            ? null
            : JsonReader.integer(vehicles, 'maintenance'),
        devicesConnected: devices == null
            ? null
            : JsonReader.integer(devices, 'connected'),
        devicesUnconnected: devices == null
            ? null
            : JsonReader.integer(devices, 'unconnected'),
        openIncidentsTotal: incidents == null
            ? null
            : JsonReader.integer(incidents, 'total'),
        criticalAlerts: alerts == null
            ? null
            : JsonReader.integer(alerts, 'count'),
        criticalAlertsPrevious: alerts == null
            ? null
            : JsonReader.integer(alerts, 'previous'),
        overdueInvoices: invoices == null
            ? null
            : JsonReader.integer(invoices, 'count'),
      ),
      vehiclesByStatus: _counts(
        body['vehiclesByStatus'],
        keyField: 'status',
        countField: 'count',
        context: 'vehiclesByStatus',
      ),
      incidentsByStatus: _counts(
        body['incidentsByStatus'],
        keyField: 'status',
        countField: 'count',
        context: 'incidentsByStatus',
      ),
      mapPoints: _mapPoints(body['map']),
      serverNow: JsonReader.dateTime(body, 'serverNow'),
    );
  }

  @override
  Future<List<DailyAlertCount>> getAlertsPerDay() async {
    final body = JsonReader.asObject(
      await api.get(ApiEndpoints.dashboardAlerts),
      context: 'dashboard alerts',
    );
    return [
      for (final day in JsonReader.objectsAt(
        body,
        'days',
        context: 'dashboard alerts',
      ))
        DailyAlertCount(
          date: JsonReader.string(day, 'date') ?? '',
          count: JsonReader.integer(day, 'count') ?? 0,
          critical: JsonReader.integer(day, 'critical') ?? 0,
        ),
    ];
  }

  @override
  Future<List<OfflineVehicle>> getOfflineVehicles({int limit = 10}) async {
    final body = JsonReader.asObject(
      await api.get(ApiEndpoints.dashboardOffline, query: {'limit': limit}),
      context: 'offline vehicles',
    );
    return [
      for (final item in JsonReader.objectsAt(
        body,
        'items',
        context: 'offline vehicles',
      ))
        _offlineOf(item),
    ];
  }

  @override
  Future<List<MaintenanceDueItem>> getMaintenanceDue({int limit = 10}) async {
    final body = JsonReader.asObject(
      await api.get(ApiEndpoints.dashboardMaintenance, query: {'limit': limit}),
      context: 'maintenance due',
    );
    return [
      for (final item in JsonReader.objectsAt(
        body,
        'items',
        context: 'maintenance due',
      ))
        _dueOf(item),
    ];
  }

  @override
  Future<List<ExpiringDocument>> getExpiringDocuments({
    int withinDays = 30,
    int limit = 10,
  }) async {
    final body = JsonReader.asObject(
      await api.get(
        ApiEndpoints.dashboardDocuments,
        query: {'withinDays': withinDays, 'limit': limit},
      ),
      context: 'expiring documents',
    );
    return [
      for (final item in JsonReader.objectsAt(
        body,
        'items',
        context: 'expiring documents',
      ))
        _documentOf(item),
    ];
  }

  @override
  Future<PageResult<MaintenanceLogEntry>> getMaintenanceLog({
    required String from,
    required String to,
    int page = 0,
    int size = 25,
  }) async {
    final body = await api.get(
      ApiEndpoints.reportMaintenance,
      query: {'from': from, 'to': to, 'page': page, 'size': size},
    );
    return JsonReader.page(body, _logOf, context: 'maintenance log');
  }

  static OfflineVehicle _offlineOf(JsonMap item) {
    final vehicle =
        JsonReader.optionalObject(item, 'vehicle') ?? const <String, dynamic>{};
    final customer =
        JsonReader.optionalObject(item, 'customer') ??
        const <String, dynamic>{};
    return OfflineVehicle(
      vehicleId: JsonReader.string(vehicle, 'id') ?? '',
      plate: JsonReader.string(vehicle, 'plate'),
      customerName: JsonReader.string(customer, 'name'),
      lastSeenAt: JsonReader.dateTime(item, 'lastSeenAt'),
    );
  }

  static MaintenanceDueItem _dueOf(JsonMap item) {
    final vehicle =
        JsonReader.optionalObject(item, 'vehicle') ?? const <String, dynamic>{};
    final remaining = JsonReader.optionalObject(item, 'remaining');
    final remainingUnit = remaining == null
        ? null
        : JsonReader.string(remaining, 'unit');
    final remainingValue = remaining == null
        ? null
        : JsonReader.number(remaining, 'value');
    return MaintenanceDueItem(
      vehicleId: JsonReader.string(vehicle, 'id'),
      vehiclePlate: JsonReader.string(vehicle, 'plate'),
      itemName: JsonReader.firstString(item, const [
        'item',
        'itemName',
        'name',
        'maintenanceItem',
        'title',
      ]),
      status: JsonReader.string(item, 'status'),
      dueAt:
          JsonReader.dateTime(item, 'dueAt') ??
          JsonReader.dateTime(item, 'dueDate'),
      remainingKm: remainingUnit == 'km'
          ? remainingValue
          : JsonReader.number(item, 'remainingKm') ??
                JsonReader.number(item, 'kmLeft'),
      remainingDays: remainingUnit == 'days'
          ? remainingValue?.toInt()
          : JsonReader.integer(item, 'remainingDays') ??
                JsonReader.integer(item, 'daysLeft'),
    );
  }

  static ExpiringDocument _documentOf(JsonMap item) {
    final vehicle =
        JsonReader.optionalObject(item, 'vehicle') ?? const <String, dynamic>{};
    return ExpiringDocument(
      vehicleId: JsonReader.string(vehicle, 'id'),
      vehiclePlate: JsonReader.string(vehicle, 'plate'),
      documentType: JsonReader.string(item, 'type'),
      number: JsonReader.string(item, 'number'),
      expiresAt: JsonReader.dateTime(item, 'expiresAt'),
      daysLeft: JsonReader.integer(item, 'daysLeft'),
    );
  }

  static MaintenanceLogEntry _logOf(JsonMap row) {
    final id = JsonReader.string(row, 'costId');
    if (id == null) {
      throw AppFailure.malformed('maintenance log');
    }
    return MaintenanceLogEntry(
      id: id,
      vehicleId: JsonReader.string(row, 'vehicleId'),
      vehiclePlate: JsonReader.string(row, 'vehiclePlate'),
      date: JsonReader.dateTime(row, 'date'),
      maintenanceType: JsonReader.string(row, 'maintenanceType'),
      workshop: JsonReader.string(row, 'workshop'),
      description: JsonReader.string(row, 'description'),
      amount: JsonReader.number(row, 'amount'),
      currency: JsonReader.string(row, 'currency'),
      odometerKm: JsonReader.number(row, 'odometerKm'),
      reference: JsonReader.string(row, 'reference'),
    );
  }

  @override
  Future<MaintenancePlanCounts> getMaintenancePlanCounts() async {
    final body = JsonReader.asObject(
      await api.get(
        ApiEndpoints.dashboardMaintenanceSummary,
        query: {'period': '7d'},
      ),
      context: 'maintenance summary',
    );
    final plans =
        JsonReader.optionalObject(body, 'plans') ?? const <String, dynamic>{};
    return MaintenancePlanCounts(
      overdue: JsonReader.integer(plans, 'overdue') ?? 0,
      dueSoon: JsonReader.integer(plans, 'dueSoon') ?? 0,
    );
  }

  @override
  Future<List<MaintenanceDueItem>> getDuePlans({
    int vehicleLimit = 50,
    int limit = 5,
  }) async {
    final vehicles = JsonReader.page(
      await api.get(
        ApiEndpoints.vehicles,
        query: {'page': 0, 'size': vehicleLimit, 'sort': 'plateNumber,asc'},
      ),
      (json) => json,
      context: 'vehicles',
    ).items;
    final due = <({MaintenanceDueItem item, double progress})>[];
    // A few vehicles at a time: one request per vehicle, without flooding the Gateway.
    const parallel = 4;
    for (var start = 0; start < vehicles.length; start += parallel) {
      final batch = vehicles.skip(start).take(parallel);
      final answers = await Future.wait([
        for (final vehicle in batch) _duePlansOf(vehicle),
      ]);
      for (final list in answers) {
        due.addAll(list);
      }
    }
    due.sort((a, b) => b.progress.compareTo(a.progress));
    return [for (final entry in due.take(limit)) entry.item];
  }

  Future<List<({MaintenanceDueItem item, double progress})>> _duePlansOf(
    JsonMap vehicle,
  ) async {
    final id = JsonReader.string(vehicle, 'id');
    if (id == null) {
      return const [];
    }
    final body = await api.get(ApiEndpoints.vehicleMaintenancePlans(id));
    final rows = body is List
        ? [for (final row in body) JsonReader.asObject(row, context: 'plans')]
        : JsonReader.page(body, (json) => json, context: 'plans').items;
    final result = <({MaintenanceDueItem item, double progress})>[];
    for (final plan in rows) {
      if (JsonReader.boolean(plan, 'active') == false) {
        continue;
      }
      final due =
          JsonReader.optionalObject(plan, 'due') ?? const <String, dynamic>{};
      final status = JsonReader.string(due, 'status')?.toUpperCase();
      if (status != 'OVERDUE' && status != 'DUE_SOON') {
        continue;
      }
      final kmLeft = JsonReader.number(due, 'remainingKm');
      final daysLeft = JsonReader.integer(due, 'remainingDays');
      result.add((
        item: MaintenanceDueItem(
          vehicleId: id,
          vehiclePlate: JsonReader.string(vehicle, 'plateNumber'),
          vehicleName: JsonReader.string(vehicle, 'vehicleModel'),
          planId: JsonReader.string(plan, 'id'),
          maintenanceType: JsonReader.string(plan, 'maintenanceType'),
          itemName: JsonReader.string(plan, 'name'),
          status: status,
          dueAt: JsonReader.dateTime(due, 'nextDueDate'),
          remainingKm: kmLeft,
          remainingDays: daysLeft,
        ),
        progress: _usedShare(
          kmLeft: kmLeft,
          everyKm: JsonReader.number(plan, 'intervalKm'),
          daysLeft: daysLeft,
          everyDays: JsonReader.number(plan, 'intervalDays'),
          overdue: status == 'OVERDUE',
        ),
      ));
    }
    return result;
  }

  /// How much of the interval is used (above 1 when overdue). The condition closest to due wins, as on the web.
  static double _usedShare({
    double? kmLeft,
    double? everyKm,
    int? daysLeft,
    double? everyDays,
    required bool overdue,
  }) {
    final shares = [
      if (kmLeft != null && everyKm != null && everyKm > 0)
        1 - kmLeft / everyKm,
      if (daysLeft != null && everyDays != null && everyDays > 0)
        1 - daysLeft / everyDays,
    ];
    if (shares.isEmpty) {
      return overdue ? 1 : 0.5;
    }
    return shares.reduce((a, b) => a > b ? a : b);
  }

  /// Counts from either a map keyed by status (`vehiclesByStatus: {"MOVING": 19, …}`) or a list of
  /// `{status, count}` rows (`incidentsByStatus`). Keys are upper-cased.
  static Map<String, int> _counts(
    Object? value, {
    required String keyField,
    required String countField,
    required String context,
  }) {
    if (value is Map) {
      return {
        for (final entry in value.entries)
          if (entry.value is num)
            entry.key.toString().toUpperCase(): (entry.value as num).toInt(),
      };
    }
    if (value is! List) {
      return const {};
    }
    return {
      for (final entry in value)
        if (entry is JsonMap && JsonReader.string(entry, keyField) != null)
          JsonReader.string(entry, keyField)!.toUpperCase():
              JsonReader.integer(entry, countField) ?? 0,
    };
  }

  static List<DashboardMapPoint> _mapPoints(Object? value) {
    if (value is! List) {
      return const [];
    }
    final points = <DashboardMapPoint>[];
    for (final entry in value) {
      if (entry is! JsonMap) {
        continue;
      }
      final lat =
          JsonReader.number(entry, 'lat') ??
          JsonReader.number(entry, 'latitude');
      final lon =
          JsonReader.number(entry, 'lon') ??
          JsonReader.number(entry, 'longitude');
      final id = JsonReader.string(entry, 'id');
      if (lat == null || lon == null || id == null) {
        continue;
      }
      points.add(
        DashboardMapPoint(
          vehicleId: id,
          latitude: lat,
          longitude: lon,
          live: JsonReader.string(entry, 'live'),
        ),
      );
    }
    return points;
  }
}
