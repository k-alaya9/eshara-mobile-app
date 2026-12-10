import '../../../core/errors/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/interceptors/auth_interceptor.dart';
import '../../../core/network/json_reader.dart';
import '../../../core/storage/token_storage.dart';
import '../domain/theft.dart';

/// Theft mode over the fleet service, as the web calls it (`src/lib/api/live/theft.ts`).
///
/// Verified on the gateway (by the web, 2026-11-04): the `GET` with the mode off, `{active: null, canActivate,
/// canCancel, openIncidents: [{id, number, title, type}], vehicle: {id, plate, name, online, companyId}}`. Not seen
/// yet: the `active` object, and the answers of `POST …/theft`, `…/theft/cancel` and `POST /auth/reauth`. They are
/// read with the web's field names, and a missing field takes the safe value.
class TheftRepositoryImpl implements TheftRepository {
  TheftRepositoryImpl({
    required this.api,
    required this.tokens,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ApiClient api;
  final TokenStorage tokens;
  final DateTime Function() _clock;

  static const _sensitive = {AuthInterceptor.noAutoRetryKey: true};

  @override
  Future<TheftState> state(String vehicleId) async {
    final body = JsonReader.asObject(
      await api.get(ApiEndpoints.vehicleTheft(vehicleId)),
      context: 'theft state',
    );
    final vehicle =
        JsonReader.optionalObject(body, 'vehicle') ?? const <String, dynamic>{};
    final active = JsonReader.optionalObject(body, 'active');
    return TheftState(
      vehicleId: vehicleId,
      active: active == null ? null : _active(active),
      canActivate: JsonReader.boolean(body, 'canActivate') ?? false,
      canCancel: JsonReader.boolean(body, 'canCancel') ?? false,
      vehicleOnline: JsonReader.boolean(vehicle, 'online'),
      openIncidents: [
        for (final item in JsonReader.objectsAt(
          body,
          'openIncidents',
          context: 'theft state',
        ))
          if (JsonReader.string(item, 'id') case final id?)
            TheftIncidentRef(
              id: id,
              number: JsonReader.string(item, 'number'),
              title: JsonReader.string(item, 'title'),
              type: JsonReader.string(item, 'type')?.toUpperCase(),
            ),
      ],
    );
  }

  static TheftActive _active(JsonMap json) {
    final incident = JsonReader.optionalObject(json, 'incident');
    final by = JsonReader.optionalObject(json, 'activatedBy');
    return TheftActive(
      since: JsonReader.dateTime(json, 'since'),
      incidentId: incident == null ? null : JsonReader.string(incident, 'id'),
      incidentNumber: incident == null
          ? null
          : JsonReader.string(incident, 'number'),
      activatedById: by == null ? null : JsonReader.string(by, 'id'),
      activatedByName: by == null ? null : JsonReader.string(by, 'name'),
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
    final trimmed = details?.trim();
    final body = await api.post(
      ApiEndpoints.vehicleTheft(vehicleId),
      body: {
        'reason': reason.wire,
        if (trimmed != null && trimmed.isNotEmpty) 'details': trimmed,
        'incident': linkIncidentId == null
            ? {'mode': 'new'}
            : {'mode': 'link', 'incidentId': linkIncidentId},
      },
      headers: {'X-Reauth-Token': reauth.value},
      extra: _sensitive,
    );
    final json = body is JsonMap ? body : const <String, dynamic>{};
    final incident = JsonReader.optionalObject(json, 'incident');
    return TheftActivation(
      incidentId: incident == null ? null : JsonReader.string(incident, 'id'),
      incidentNumber: incident == null
          ? null
          : JsonReader.string(incident, 'number'),
      since: JsonReader.dateTime(json, 'since'),
    );
  }

  @override
  Future<void> cancel(
    String vehicleId, {
    required TheftEndReason reason,
    String note = '',
    required String password,
  }) async {
    await api.post(
      ApiEndpoints.vehicleTheftCancel(vehicleId),
      body: {'reason': reason.wire, 'note': note.trim(), 'password': password},
      extra: _sensitive,
    );
  }

  /// Sent with the current token but outside the 401 handling: a wrong password must not end the session or
  /// trigger a refresh (the web does the same). The token key is `reauthToken`, `token` or `oneTimeToken`.
  @override
  Future<ReauthToken> reauthenticate({
    required String password,
    required String operation,
  }) async {
    final current = await tokens.read();
    final body = JsonReader.asObject(
      await api.post(
        ApiEndpoints.reauth,
        body: {'password': password, 'operation': operation},
        headers: {
          if (current != null) 'Authorization': 'Bearer ${current.accessToken}',
        },
        extra: {AuthInterceptor.skipAuthKey: true, ..._sensitive},
      ),
      context: 'reauth',
    );
    final value = JsonReader.firstString(body, const [
      'reauthToken',
      'token',
      'oneTimeToken',
    ]);
    if (value == null) {
      throw AppFailure.malformed('reauth');
    }
    final seconds = JsonReader.integer(body, 'expiresIn') ?? 600;
    return ReauthToken(
      value: value,
      expiresAt: _clock().toUtc().add(Duration(seconds: seconds)),
    );
  }
}
