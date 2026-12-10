import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/json_reader.dart';
import '../domain/maintenance.dart';

/// Reads only. The plan rows come from `MaintenancePlanResponse` (`due` → `DUE`), the vehicle documents from
/// `dashboard/documents` (`{vehicle {id, plate}, type, number, expiresAt, daysLeft}`), the licences from
/// `DriverResponse.licenseExpiry`.
class MaintenanceRepositoryImpl implements MaintenanceRepository {
  MaintenanceRepositoryImpl({required this.api});

  final ApiClient api;

  /// Drivers are read 100 at a time, up to this many pages.
  static const driverPages = 10;

  @override
  Future<List<MaintenanceCard>> plansOf(MaintenanceVehicleRef vehicle) async {
    final body = await api.get(
      ApiEndpoints.vehicleMaintenancePlans(vehicle.id),
    );
    final rows = body is List
        ? [for (final row in body) JsonReader.asObject(row, context: 'plans')]
        : JsonReader.page(body, (json) => json, context: 'plans').items;
    return [
      for (final plan in rows)
        if (JsonReader.boolean(plan, 'active') != false)
          ?_cardOf(plan, vehicle),
    ];
  }

  /// A `YYYY-MM-DD` (or the date part of an instant) as that calendar day, not moved across time zones.
  static DateTime? _calendarDay(String? raw) {
    if (raw == null || raw.length < 10) {
      return null;
    }
    final parsed = DateTime.tryParse(raw.substring(0, 10));
    return parsed == null
        ? null
        : DateTime(parsed.year, parsed.month, parsed.day);
  }

  static MaintenanceCard? _cardOf(JsonMap plan, MaintenanceVehicleRef vehicle) {
    final id = JsonReader.string(plan, 'id');
    if (id == null) {
      return null;
    }
    final due =
        JsonReader.optionalObject(plan, 'due') ?? const <String, dynamic>{};
    return MaintenanceCard(
      vehicle: vehicle,
      planId: id,
      stage: MaintenanceStage.fromRaw(JsonReader.string(due, 'status')),
      name: JsonReader.string(plan, 'name'),
      maintenanceType: JsonReader.string(plan, 'maintenanceType'),
      remainingKm: JsonReader.number(due, 'remainingKm'),
      remainingDays: JsonReader.integer(due, 'remainingDays'),
      nextDueKm: JsonReader.number(due, 'nextDueKm'),
      nextDueDate: _calendarDay(JsonReader.string(due, 'nextDueDate')),
      intervalKm: JsonReader.number(plan, 'intervalKm'),
      intervalDays: JsonReader.integer(plan, 'intervalDays'),
    );
  }

  @override
  Future<List<ExpiringItem>> expiringVehicleDocuments({
    int withinDays = 30,
    int limit = 50,
  }) async {
    final body = JsonReader.asObject(
      await api.get(
        ApiEndpoints.dashboardDocuments,
        query: {'withinDays': withinDays, 'limit': limit},
      ),
      context: 'expiring documents',
    );
    final items = <ExpiringItem>[];
    for (final row in JsonReader.objectsAt(
      body,
      'items',
      context: 'expiring documents',
    )) {
      final expires = _calendarDay(JsonReader.string(row, 'expiresAt'));
      if (expires == null) {
        continue;
      }
      final vehicle =
          JsonReader.optionalObject(row, 'vehicle') ??
          const <String, dynamic>{};
      items.add(
        ExpiringItem(
          kind: ExpiringKind.vehicleDocument,
          expiresAt: expires,
          ownerId: JsonReader.string(vehicle, 'id'),
          ownerName: JsonReader.string(vehicle, 'plate'),
          documentType: JsonReader.string(row, 'type'),
          number: JsonReader.string(row, 'number'),
          daysLeft: JsonReader.integer(row, 'daysLeft'),
        ),
      );
    }
    return items;
  }

  @override
  Future<List<ExpiringItem>> expiringDriverLicences({
    required DateTime today,
    int withinDays = 30,
  }) async {
    final start = DateTime(today.year, today.month, today.day);
    final end = start.add(Duration(days: withinDays));
    final items = <ExpiringItem>[];
    for (var page = 0; page < driverPages; page++) {
      final result = JsonReader.page(
        await api.get(ApiEndpoints.drivers, query: {'page': page, 'size': 100}),
        (json) => json,
        context: 'drivers',
      );
      for (final driver in result.items) {
        final day = _calendarDay(JsonReader.string(driver, 'licenseExpiry'));
        if (day == null) {
          continue;
        }
        if (day.isBefore(start) || day.isAfter(end)) {
          continue;
        }
        items.add(
          ExpiringItem(
            kind: ExpiringKind.driverLicence,
            expiresAt: day,
            ownerId: JsonReader.string(driver, 'id'),
            ownerName: JsonReader.string(driver, 'fullName'),
            number: JsonReader.string(driver, 'licenseNumber'),
            daysLeft: day.difference(start).inDays,
          ),
        );
      }
      if (!result.hasNext) {
        break;
      }
    }
    return items;
  }
}
