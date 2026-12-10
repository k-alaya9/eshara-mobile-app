import '../../../../core/errors/app_failure.dart';
import '../../../../core/network/json_reader.dart';
import '../../domain/entities/alert.dart';
import '../../domain/repositories/alert_repository.dart';
import '../datasources/alert_remote_data_source.dart';

class AlertRepositoryImpl implements AlertRepository {
  AlertRepositoryImpl({required this.remote});

  final AlertRemoteDataSource remote;

  @override
  Future<PageResult<AlertOccurrence>> listAlerts(AlertQuery query) async {
    final page = await remote.listOccurrences(query);
    return PageResult<AlertOccurrence>(
      items: [for (final dto in page.items) dto.toEntity()],
      page: page.page,
      size: page.size,
      totalElements: page.totalElements,
      totalPages: page.totalPages,
    );
  }

  @override
  Future<AlertOccurrence> getAlert(String id) async =>
      (await remote.getOccurrence(id)).toEntity();

  @override
  Future<AlertOccurrence> acknowledgeAlert(String id) async =>
      (await remote.acknowledge(id)).toEntity();

  @override
  Future<AlertOccurrence> linkAlertToIncident(
    String alertId,
    String incidentId,
  ) async {
    await remote.linkToIncident(alertId, incidentId);
    // The link answer carries no alert body, so the alert is read back for the caller.
    return getAlert(alertId);
  }

  @override
  Future<AlertOccurrence> resolveAlert(
    String id, {
    required String resolution,
  }) async {
    final text = resolution.trim();
    if (text.isEmpty) {
      throw ArgumentError.value(resolution, 'resolution', 'must not be empty');
    }
    return (await remote.resolve(id, resolution: text)).toEntity();
  }

  @override
  Future<PageResult<AlertType>> listAlertTypes({
    int page = 0,
    int size = 50,
  }) async {
    final result = await remote.listAlertTypes(page: page, size: size);
    return PageResult<AlertType>(
      items: [for (final json in result.items) _alertTypeOf(json)],
      page: result.page,
      size: result.size,
      totalElements: result.totalElements,
      totalPages: result.totalPages,
    );
  }

  static AlertType _alertTypeOf(JsonMap json) {
    final id = JsonReader.string(json, 'id');
    final code = JsonReader.string(json, 'code');
    if (id == null || code == null) {
      throw AppFailure.malformed('alert type');
    }
    return AlertType(
      id: id,
      code: code,
      name: JsonReader.string(json, 'name'),
      status: JsonReader.string(json, 'status'),
    );
  }
}
