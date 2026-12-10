import '../../../core/errors/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/json_reader.dart';
import '../../alerts/domain/entities/alert.dart';
import '../../alerts/domain/repositories/alert_repository.dart';
import '../../auth/domain/entities/auth_session.dart';
import '../../dashboard/domain/entities/dashboard.dart';
import '../../dashboard/domain/repositories/dashboard_repository.dart';
import '../../fleet/domain/repositories/vehicle_repository.dart';
import '../../incidents/domain/entities/incident.dart';
import '../../incidents/domain/repositories/incident_repository.dart';
import '../domain/home_snapshot.dart';

/// Builds the home screen from the existing endpoints. There is no home endpoint, so it reads:
///
/// - counts: `GET /dashboard/api/v1/dashboard/summary` (`vehiclesByStatus`, `kpis.openIncidents`);
/// - the incident strip: the newest open incident (`GET /incident-provider/api/v1/incidents`), a theft first;
/// - the latest alerts: open alerts of severity medium or higher (`GET /alert-engine/api/v1/alert-occurrences`);
/// - «needs attention»: due maintenance plans (`maintenance/summary`, then each vehicle's plans) and documents
///   expiring within 30 days (`GET /dashboard/api/v1/dashboard/documents`);
/// - the company name: `GET /cmp/api/v1/companies/{id}` (needs `COMPANY_READ`; left out when refused).
abstract interface class HomeRepository {
  /// [full] also reads the slow sections (maintenance and documents). When false they are taken from [previous]:
  /// the screen polls every 10 s, and those sections change daily, not by the second.
  Future<HomeSnapshot> load({
    required AuthSession session,
    HomeSnapshot? previous,
    bool full = true,
  });
}

class HomeRepositoryImpl implements HomeRepository {
  HomeRepositoryImpl({
    required this.dashboard,
    required this.alerts,
    required this.incidents,
    required this.vehicles,
    required this.api,
  });

  final DashboardRepository dashboard;
  final AlertRepository alerts;
  final IncidentRepository incidents;
  final VehicleRepository vehicles;
  final ApiClient api;

  static const _importantSeverities = {'MEDIUM', 'HIGH', 'CRITICAL'};
  static const _closedIncidents = {
    IncidentStatus.resolved,
    IncidentStatus.closed,
    IncidentStatus.falsePositive,
  };
  static const _listLimit = 5;

  /// Plates and names do not change while the app runs; reading them once saves a request per row and poll.
  final Map<String, ({String plate, String? name})> _vehicles = {};
  Map<String, String>? _alertTypeNames;
  final Map<String, String?> _companyNames = {};

  @override
  Future<HomeSnapshot> load({
    required AuthSession session,
    HomeSnapshot? previous,
    bool full = true,
  }) async {
    final summaryCall = dashboard.getSummary();
    final alertCall = _optional(
      () => alerts.listAlerts(const AlertQuery(status: 'OPEN', size: 20)),
    );
    final incidentCall = _optional(
      () => incidents.listIncidents(const IncidentQuery(size: 20)),
    );
    final companyCall = _companyName(session.user.companyId);
    final typesCall = _alertTypes();
    final planCall = full
        ? _optional(dashboard.getMaintenancePlanCounts)
        : null;
    final documentCall = full
        ? _optional(
            () => dashboard.getExpiringDocuments(withinDays: 30, limit: 10),
          )
        : null;

    final summary = await summaryCall;
    final alertPage = await alertCall;
    final incidentPage = await incidentCall;
    final companyName = await companyCall;
    final typeNames = await typesCall;

    final open = [
      for (final incident in incidentPage?.items ?? const <Incident>[])
        if (!_closedIncidents.contains(incident.status)) incident,
    ];
    final bannerIncident = open.where(_isTheft).firstOrNull ?? open.firstOrNull;
    final important = [
      for (final alert in alertPage?.items ?? const <AlertOccurrence>[])
        if (_importantSeverities.contains(alert.severity?.toUpperCase())) alert,
    ].take(_listLimit).toList();

    await _loadVehicles({
      for (final alert in important) ?alert.vehicleId,
      ?bannerIncident?.vehicleId,
    });

    List<HomeAttentionItem> attention;
    int overdue;
    if (full) {
      final plans = await planCall;
      final due = plans != null && plans.waiting > 0
          ? await _optional(() => dashboard.getDuePlans(limit: _listLimit))
          : null;
      final documents = await documentCall;
      attention = [
        for (final item in due ?? const <MaintenanceDueItem>[])
          _maintenanceItem(item),
        for (final document in documents ?? const <ExpiringDocument>[])
          _documentItem(document),
      ]..sort((a, b) => a.urgency.compareTo(b.urgency));
      attention = attention.take(_listLimit).toList();
      overdue = plans?.overdue ?? 0;
    } else {
      attention = previous?.attention ?? const [];
      overdue = previous?.overdueMaintenance ?? 0;
    }

    return HomeSnapshot(
      firstName: session.profile?.firstName,
      companyName: companyName,
      counts: _counts(summary.vehiclesByStatus),
      banner: bannerIncident == null ? null : _banner(bannerIncident),
      alerts: [for (final alert in important) _alertItem(alert, typeNames)],
      attention: attention,
      openAlerts: alertPage?.totalElements ?? previous?.openAlerts ?? 0,
      openIncidents: summary.kpis.openIncidentsTotal ?? open.length,
      overdueMaintenance: overdue,
    );
  }

  static Map<VehicleLiveStatus, int> _counts(Map<String, int> raw) {
    final counts = <VehicleLiveStatus, int>{};
    for (final entry in raw.entries) {
      final status = VehicleLiveStatus.fromRaw(entry.key);
      counts[status] = (counts[status] ?? 0) + entry.value;
    }
    return counts;
  }

  static bool _isTheft(Incident incident) =>
      incident.incidentType.toUpperCase().contains('THEFT');

  HomeIncidentBanner _banner(Incident incident) {
    final vehicle = _vehicles[incident.vehicleId];
    return HomeIncidentBanner(
      incidentId: incident.id,
      vehicleId: incident.vehicleId,
      theft: _isTheft(incident),
      statusRaw: incident.statusRaw,
      vehiclePlate: vehicle?.plate,
      vehicleName: vehicle?.name,
      detectedAt: incident.detectedAt,
    );
  }

  HomeAlertItem _alertItem(AlertOccurrence alert, Map<String, String> names) {
    return HomeAlertItem(
      id: alert.id,
      code: alert.code,
      typeName: names[alert.code],
      severity: alert.severity?.toUpperCase(),
      vehiclePlate: _vehicles[alert.vehicleId]?.plate,
      detectedAt: alert.lastDetectedAt ?? alert.detectedAt,
    );
  }

  static HomeAttentionItem _maintenanceItem(MaintenanceDueItem item) {
    return HomeAttentionItem(
      kind: AttentionKind.maintenance,
      vehicleId: item.vehicleId,
      vehiclePlate: item.vehiclePlate,
      vehicleName: item.vehicleName,
      maintenanceType: item.maintenanceType,
      itemName: item.itemName,
      overdue: item.isOverdue,
      remainingKm: item.remainingKm,
      remainingDays: item.remainingDays,
    );
  }

  static HomeAttentionItem _documentItem(ExpiringDocument document) {
    return HomeAttentionItem(
      kind: AttentionKind.document,
      vehicleId: document.vehicleId,
      vehiclePlate: document.vehiclePlate,
      documentType: document.documentType,
      remainingDays: document.daysLeft,
      expiresAt: document.expiresAt,
    );
  }

  Future<void> _loadVehicles(Set<String> ids) async {
    final missing = ids.where((id) => !_vehicles.containsKey(id));
    await Future.wait([
      for (final id in missing)
        _optional(() => vehicles.getVehicle(id)).then((vehicle) {
          if (vehicle != null) {
            _vehicles[id] = (plate: vehicle.plate, name: vehicle.name);
          }
        }),
    ]);
  }

  Future<Map<String, String>> _alertTypes() async {
    final known = _alertTypeNames;
    if (known != null) {
      return known;
    }
    final page = await _optional(() => alerts.listAlertTypes(size: 100));
    final names = {
      for (final type in page?.items ?? const <AlertType>[])
        if (type.name != null) type.code: type.name!,
    };
    if (page != null) {
      _alertTypeNames = names;
    }
    return names;
  }

  Future<String?> _companyName(String? companyId) async {
    if (companyId == null) {
      return null;
    }
    if (_companyNames.containsKey(companyId)) {
      return _companyNames[companyId];
    }
    final body = await _optional(
      () => api.get(ApiEndpoints.company(companyId)),
    );
    final name = body is JsonMap ? JsonReader.string(body, 'name') : null;
    if (body != null) {
      _companyNames[companyId] = name;
    }
    return name;
  }

  /// A section the screen can do without: a refusal or a broken answer leaves it out. A lost connection, a
  /// session end or maintenance is the whole screen's problem, so it is thrown.
  static Future<T?> _optional<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on AppFailure catch (failure) {
      return switch (failure.kind) {
        FailureKind.network ||
        FailureKind.timeout ||
        FailureKind.sessionEnded ||
        FailureKind.unauthorized ||
        FailureKind.maintenance => throw failure,
        _ => null,
      };
    }
  }
}
