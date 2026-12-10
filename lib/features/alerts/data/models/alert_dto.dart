import '../../../../core/errors/app_failure.dart';
import '../../../../core/network/json_reader.dart';
import '../../domain/entities/alert.dart';

/// `GET /alert-engine/api/v1/alert-occurrences` items and `GET …/{id}`. Field names are the ones the web client
/// reads from the gateway (`alertCode`, `detectedAt`, `occurrenceCount`, `incidentId`, …).
class AlertOccurrenceDto {
  const AlertOccurrenceDto({
    required this.id,
    required this.code,
    this.fields = const {},
  });

  factory AlertOccurrenceDto.fromJson(JsonMap json) {
    final id = JsonReader.string(json, 'id');
    final code = JsonReader.firstString(json, const ['alertCode', 'code']);
    if (id == null || code == null) {
      throw AppFailure.malformed('alert occurrence');
    }
    return AlertOccurrenceDto(id: id, code: code, fields: json);
  }

  final String id;
  final String code;
  final JsonMap fields;

  AlertOccurrence toEntity() {
    final json = fields;
    final statusRaw = JsonReader.string(json, 'status');
    return AlertOccurrence(
      id: id,
      code: code,
      status: AlertStatus.fromRaw(statusRaw),
      statusRaw: statusRaw,
      severity: JsonReader.string(json, 'severity'),
      vehicleId: JsonReader.string(json, 'vehicleId'),
      driverId: JsonReader.string(json, 'driverId'),
      companyId: JsonReader.string(json, 'companyId'),
      detectedAt:
          JsonReader.dateTime(json, 'detectedAt') ??
          JsonReader.dateTime(json, 'createdAt'),
      lastDetectedAt:
          JsonReader.dateTime(json, 'lastDetectedAt') ??
          JsonReader.dateTime(json, 'updatedAt'),
      occurrenceCount: JsonReader.integer(json, 'occurrenceCount') ?? 1,
      incidentId: JsonReader.string(json, 'incidentId'),
      latitude: JsonReader.number(json, 'latitude'),
      longitude: JsonReader.number(json, 'longitude'),
      speedKmh: JsonReader.number(json, 'speed'),
      measuredValue: JsonReader.number(json, 'measuredValue'),
      acknowledgedAt: JsonReader.dateTime(json, 'acknowledgedAt'),
      resolution: JsonReader.string(json, 'resolution'),
      message: JsonReader.firstString(json, const ['description', 'message']),
    );
  }
}
