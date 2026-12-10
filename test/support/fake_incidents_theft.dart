import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/core/network/json_reader.dart';
import 'package:fleet_platform_mobile/features/incidents/domain/entities/incident.dart';
import 'package:fleet_platform_mobile/features/incidents/domain/repositories/incident_repository.dart';
import 'package:fleet_platform_mobile/features/theft/domain/theft.dart';

/// An [IncidentRepository] with the two reads the customer screens use. Any other call fails the test.
class FakeIncidentRepository implements IncidentRepository {
  FakeIncidentRepository([List<Incident>? incidents])
    : incidents = incidents ?? demoIncidents();

  List<Incident> incidents;

  @override
  Future<PageResult<Incident>> listIncidents(IncidentQuery query) async {
    final items = incidents
        .where((i) => query.vehicleId == null || i.vehicleId == query.vehicleId)
        .toList();
    return PageResult(
      items: items,
      page: 0,
      size: items.length,
      totalElements: items.length,
      totalPages: 1,
    );
  }

  @override
  Future<Incident> getIncident(String id) async {
    final found = incidents.where((i) => i.id == id).firstOrNull;
    if (found == null) {
      throw const AppFailure(
        kind: FailureKind.notFound,
        message: 'not found',
        statusCode: 404,
      );
    }
    return found;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('not used by the customer screens');
}

List<Incident> demoIncidents() {
  final now = DateTime.now().toUtc();
  return [
    Incident(
      id: '91',
      incidentNumber: 'INC-2026-0415',
      incidentType: 'THEFT',
      status: IncidentStatus.escalated,
      statusRaw: 'ESCALATED',
      severity: 'CRITICAL',
      vehicleId: '2',
      detectedAt: now.subtract(const Duration(minutes: 37)),
    ),
    Incident(
      id: '92',
      incidentNumber: 'INC-2026-0416',
      incidentType: 'GEOFENCE_BREACH',
      typeName: 'دخول منطقة ممنوعة',
      status: IncidentStatus.acknowledged,
      statusRaw: 'ACKNOWLEDGED',
      severity: 'HIGH',
      vehicleId: '1',
      claimedBy: 'agent-7',
      detectedAt: now.subtract(const Duration(minutes: 5)),
      timeline: [
        IncidentTimelineEntry(
          action: 'CREATED',
          performedAt: now.subtract(const Duration(minutes: 5)),
        ),
        IncidentTimelineEntry(
          action: 'CLAIMED',
          performedAt: now.subtract(const Duration(minutes: 4)),
        ),
        IncidentTimelineEntry(
          action: 'NOTE_ADDED',
          description: 'internal: call the police contact',
          performedAt: now.subtract(const Duration(minutes: 3)),
        ),
      ],
    ),
    Incident(
      id: '80',
      incidentNumber: 'INC-2026-0390',
      incidentType: 'TOWING',
      typeName: 'سحب',
      status: IncidentStatus.closed,
      statusRaw: 'CLOSED',
      severity: 'MEDIUM',
      vehicleId: '3',
      detectedAt: now.subtract(const Duration(days: 3)),
      closedAt: now.subtract(const Duration(days: 2)),
      resolution: 'استرجاع',
    ),
  ];
}

/// A [TheftRepository] scripted by the test. It records what was sent; no password is kept beyond the call.
class FakeTheftRepository implements TheftRepository {
  final Map<String, TheftState> states = {};
  String correctPassword = 'secret';
  AppFailure? activateFailure;
  int activateCalls = 0;
  int cancelCalls = 0;
  final List<String> operations = [];
  ({TheftReason reason, String? details, String? link, String token})?
  lastActivation;
  TheftEndReason? lastCancelReason;

  TheftState stateOf(String vehicleId) =>
      states[vehicleId] ?? TheftState(vehicleId: vehicleId, canActivate: true);

  @override
  Future<TheftState> state(String vehicleId) async => stateOf(vehicleId);

  @override
  Future<ReauthToken> reauthenticate({
    required String password,
    required String operation,
  }) async {
    operations.add(operation);
    if (password != correctPassword) {
      throw const AppFailure(
        kind: FailureKind.unauthorized,
        message: 'wrong',
        statusCode: 401,
        code: 'AUTH-001',
      );
    }
    return ReauthToken(
      value: 'one-time',
      expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 10)),
    );
  }

  @override
  Future<TheftActivation> activate(
    String vehicleId, {
    required TheftReason reason,
    String? details,
    String? linkIncidentId,
    required ReauthToken reauth,
  }) async {
    activateCalls++;
    lastActivation = (
      reason: reason,
      details: details,
      link: linkIncidentId,
      token: reauth.value,
    );
    final failure = activateFailure;
    if (failure != null) {
      throw failure;
    }
    states[vehicleId] = TheftState(
      vehicleId: vehicleId,
      canCancel: true,
      active: TheftActive(
        since: DateTime.now().toUtc(),
        incidentId: '91',
        incidentNumber: 'INC-2026-0415',
      ),
    );
    return TheftActivation(incidentId: '91', incidentNumber: 'INC-2026-0415');
  }

  @override
  Future<void> cancel(
    String vehicleId, {
    required TheftEndReason reason,
    String note = '',
    required String password,
  }) async {
    cancelCalls++;
    if (password != correctPassword) {
      throw const AppFailure(
        kind: FailureKind.unauthorized,
        message: 'wrong',
        statusCode: 401,
      );
    }
    lastCancelReason = reason;
    states[vehicleId] = TheftState(vehicleId: vehicleId, canActivate: true);
  }
}
