import '../../../../core/errors/app_failure.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json_reader.dart';
import '../../domain/entities/trip.dart';
import '../models/trip_dto.dart';

class TripRemoteDataSource {
  const TripRemoteDataSource(this._api);

  final ApiClient _api;

  /// `GET /trip-service/trips`. Throws `serviceUnavailable` when the service is down.
  Future<PageResult<TripDto>> searchTrips(TripQuery query) async {
    final body = await _api.get(
      ApiEndpoints.trips,
      query: {
        'from': query.from,
        'to': query.to,
        'vehicleId': query.vehicleId,
        'driverId': query.driverId,
        'customerId': query.customerId,
        'status': query.status,
        'origin': 'AUTOMATIC',
        'page': query.page,
        'size': query.size,
        'sort': 'tripTime,desc',
      },
    );
    return JsonReader.page(body, TripDto.fromJson, context: 'trip list');
  }

  /// `GET /reports/api/v1/reports/trips`. The report takes `companyId` where the trip service takes `customerId`.
  Future<PageResult<TripReportRowDto>> searchTripReport(
    TripQuery query,
  ) async => (await searchTripReportWithTotals(query)).page;

  /// The report page and its `totals` (`distanceKm`, `drivingHours`, `idleHours`) for the whole period.
  Future<({PageResult<TripReportRowDto> page, TripTotals? totals})>
  searchTripReportWithTotals(TripQuery query) async {
    final body = await _api.get(
      ApiEndpoints.reportTrips,
      query: {
        'from': query.from,
        'to': query.to,
        'vehicleId': query.vehicleId,
        'driverId': query.driverId,
        'companyId': query.customerId,
        'status': query.status,
        'page': query.page,
        'size': query.size,
        'sort': 'startTime,desc',
      },
    );
    final page = JsonReader.page(
      body,
      TripReportRowDto.fromJson,
      context: 'trip report',
    );
    final totals = body is JsonMap
        ? JsonReader.optionalObject(body, 'totals')
        : null;
    return (
      page: page,
      totals: totals == null
          ? null
          : TripTotals(
              distanceKm: JsonReader.number(totals, 'distanceKm'),
              drivingHours: JsonReader.number(totals, 'drivingHours'),
              idleHours: JsonReader.number(totals, 'idleHours'),
            ),
    );
  }

  Future<TripDto> getTrip(String id) async {
    final json = JsonReader.asObject(
      await _api.get(ApiEndpoints.trip(id)),
      context: 'trip',
    );
    return TripDto.fromJson(json);
  }

  /// The running trip of a vehicle. Null when none is running (the gateway answers 404).
  Future<TripDto?> activeTrip(String vehicleId) async {
    try {
      final json = JsonReader.asObject(
        await _api.get(
          ApiEndpoints.activeTrips,
          query: {'vehicleId': vehicleId},
        ),
        context: 'active trip',
      );
      return TripDto.fromJson(json);
    } on AppFailure catch (failure) {
      if (failure.kind == FailureKind.notFound) {
        return null;
      }
      rethrow;
    }
  }

  Future<PageResult<TimelineEventDto>> timeline(
    String id, {
    required int page,
    required int size,
  }) async {
    final body = await _api.get(
      ApiEndpoints.tripTimeline(id),
      query: {'page': page, 'size': size},
    );
    return JsonReader.page(
      body,
      TimelineEventDto.fromJson,
      context: 'trip timeline',
    );
  }

  /// `GET …/stops`: a bare array (OpenAPI), or an object with `stops` / `content` on older builds.
  Future<List<StopDto>> stops(String id) async {
    final raw = await _api.get(ApiEndpoints.tripStops(id));
    if (raw is List) {
      return [
        for (final entry in raw)
          StopDto.fromJson(JsonReader.asObject(entry, context: 'trip stops')),
      ];
    }
    final body = JsonReader.asObject(raw, context: 'trip stops');
    final key = body.containsKey('stops') ? 'stops' : 'content';
    return [
      for (final entry in JsonReader.objectsAt(
        body,
        key,
        context: 'trip stops',
      ))
        StopDto.fromJson(entry),
    ];
  }

  /// `GET …/playback` with its `timeline` and `truncated` flag.
  Future<TripPlayback> playbackDetails(String id, {required int limit}) async {
    final body = JsonReader.asObject(
      await _api.get(ApiEndpoints.tripPlayback(id), query: {'limit': limit}),
      context: 'trip playback',
    );
    return TripPlayback(
      points: [
        for (final entry in JsonReader.requiredObjectsAt(
          body,
          'points',
          context: 'trip playback',
        ))
          RoutePointDto.fromJson(entry).toEntity(),
      ],
      events: [
        for (final entry in JsonReader.objectsAt(
          body,
          'timeline',
          context: 'trip playback',
        ))
          if (JsonReader.string(entry, 'eventType') case final type?)
            TripTimelineEvent(
              type: type.toUpperCase(),
              at: JsonReader.dateTime(entry, 'timestamp'),
              latitude: JsonReader.number(entry, 'latitude'),
              longitude: JsonReader.number(entry, 'longitude'),
              speedKmh: JsonReader.number(entry, 'speedKmh'),
              speedLimitKmh: JsonReader.number(entry, 'speedLimitKmh'),
              durationSeconds: JsonReader.number(entry, 'durationSeconds'),
            ),
      ],
      truncated: JsonReader.boolean(body, 'truncated') ?? false,
    );
  }

  /// `GET …/playback`. Route points are read under `points`.
  Future<List<RoutePointDto>> playback(
    String id, {
    required int intervalSeconds,
    required int limit,
    String? from,
    String? to,
  }) async {
    final body = JsonReader.asObject(
      await _api.get(
        ApiEndpoints.tripPlayback(id),
        query: {
          'intervalSeconds': intervalSeconds,
          'limit': limit,
          'from': from,
          'to': to,
        },
      ),
      context: 'trip playback',
    );
    return [
      for (final entry in JsonReader.requiredObjectsAt(
        body,
        'points',
        context: 'trip playback',
      ))
        RoutePointDto.fromJson(entry),
    ];
  }
}
