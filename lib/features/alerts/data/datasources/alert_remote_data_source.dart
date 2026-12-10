import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json_reader.dart';
import '../../domain/entities/alert.dart';
import '../models/alert_dto.dart';

class AlertRemoteDataSource {
  const AlertRemoteDataSource(this._api);

  final ApiClient _api;

  Future<PageResult<AlertOccurrenceDto>> listOccurrences(
    AlertQuery query,
  ) async {
    final body = await _api.get(
      ApiEndpoints.alertOccurrences,
      query: {
        'alertCode': query.alertCode,
        'status': query.status,
        'severity': query.severity,
        'vehicleId': query.vehicleId,
        'fleetId': query.fleetId,
        'companyId': query.companyId,
        'hasIncident': query.hasIncident,
        'from': query.from,
        'to': query.to,
        'page': query.page,
        'size': query.size,
        'sort': 'detectedAt,desc',
      },
    );
    return JsonReader.page(
      body,
      AlertOccurrenceDto.fromJson,
      context: 'alert list',
    );
  }

  Future<AlertOccurrenceDto> getOccurrence(String id) async {
    final json = JsonReader.asObject(
      await _api.get(ApiEndpoints.alertOccurrence(id)),
      context: 'alert',
    );
    return AlertOccurrenceDto.fromJson(json);
  }

  Future<AlertOccurrenceDto> acknowledge(String id) async {
    final json = JsonReader.asObject(
      await _api.post(ApiEndpoints.alertAcknowledge(id)),
      context: 'acknowledged alert',
    );
    return AlertOccurrenceDto.fromJson(json);
  }

  Future<void> linkToIncident(String alertId, String incidentId) {
    return _api.post(
      ApiEndpoints.alertIncidentLink(alertId),
      body: {'incidentId': incidentId},
    );
  }

  Future<AlertOccurrenceDto> resolve(
    String id, {
    required String resolution,
  }) async {
    final json = JsonReader.asObject(
      await _api.post(
        ApiEndpoints.alertResolve(id),
        body: {'resolution': resolution},
      ),
      context: 'resolved alert',
    );
    return AlertOccurrenceDto.fromJson(json);
  }

  /// `GET /alert-engine/api/v1/alerts`: the alert type catalogue.
  Future<PageResult<JsonMap>> listAlertTypes({
    required int page,
    required int size,
  }) async {
    final body = await _api.get(
      ApiEndpoints.alertTypes,
      query: {
        'status': 'ACTIVE',
        'page': page,
        'size': size,
        'sort': 'code,asc',
      },
    );
    return JsonReader.page(body, (json) => json, context: 'alert types');
  }
}
