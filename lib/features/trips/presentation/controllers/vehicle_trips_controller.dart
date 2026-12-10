import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/cache/cache_store.dart';
import '../../../../core/connectivity/connectivity_service.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/state/view_status.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/trip.dart';
import '../../domain/repositories/trip_repository.dart';

enum TripPeriod { today, yesterday, week, custom }

/// The trips of one vehicle in a period (M12), from the trip report (the web's source, so the numbers match it).
///
/// - Completed trips only: a running trip is not counted until it ends (M12 rule 2).
/// - The summary is the report's `totals` for the whole period; when the trip service answered instead (no
///   `REPORT_READ`), it is summed from the trips loaded.
/// - 30 trips at a time; the last period is cached per vehicle for offline use, where the period cannot change.
class VehicleTripsController extends GetxController {
  VehicleTripsController({
    TripRepository? repository,
    AuthController? auth,
    CacheStore? cache,
    ConnectivityService? connectivity,
    DateTime Function()? clock,
    this.initialVehicleId,
  }) : _injectedRepository = repository,
       _injectedAuth = auth,
       _injectedCache = cache,
       _injectedConnectivity = connectivity,
       _clock = clock ?? DateTime.now;

  /// The vehicle; when null it comes from the route argument.
  final String? initialVehicleId;

  static const pageSize = 30;

  /// The longest custom period (S10's limit is not in the backend contract; 31 days keeps a report small).
  static const maxCustomDays = 31;

  final TripRepository? _injectedRepository;
  final AuthController? _injectedAuth;
  final CacheStore? _injectedCache;
  final ConnectivityService? _injectedConnectivity;
  final DateTime Function() _clock;
  late String? _vehicleId = initialVehicleId;

  TripRepository get _repository =>
      _injectedRepository ?? Get.find<TripRepository>();
  AuthController get _auth => _injectedAuth ?? Get.find<AuthController>();
  CacheStore get _cache => _injectedCache ?? Get.find<CacheStore>();
  ConnectivityService get _connectivity =>
      _injectedConnectivity ?? Get.find<ConnectivityService>();

  final period = TripPeriod.today.obs;
  final customRange = Rxn<DateTimeRange>();
  final trips = <Trip>[].obs;
  final totals = Rxn<TripTotals>();
  final totalTrips = 0.obs;
  final status = ViewStatus.idle.obs;
  final failure = Rxn<AppFailure>();
  final offline = false.obs;
  final hasMore = false.obs;
  final loadingMore = false.obs;
  final lastSync = Rxn<DateTime>();

  int _page = 0;
  int _generation = 0;

  String? get vehicleId => _vehicleId;

  @override
  void onInit() {
    super.onInit();
    final argument = Get.arguments;
    if (_vehicleId == null && argument is String && argument.isNotEmpty) {
      _vehicleId = argument;
    }
    _restoreCache();
    offline.value = !_connectivity.online.value;
    unawaited(load());
  }

  /// The chosen period as report days (`YYYY-MM-DD`, local), both inclusive.
  ({String from, String to}) get range {
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    final (start, end) = switch (period.value) {
      TripPeriod.today => (today, today),
      TripPeriod.yesterday => (
        today.subtract(const Duration(days: 1)),
        today.subtract(const Duration(days: 1)),
      ),
      TripPeriod.week => (today.subtract(const Duration(days: 6)), today),
      TripPeriod.custom => (
        customRange.value?.start ?? today,
        customRange.value?.end ?? today,
      ),
    };
    return (from: _day(start), to: _day(end));
  }

  /// Trips by day, the newest day first; within a day, the oldest trip first (M12).
  List<MapEntry<String, List<Trip>>> get byDay {
    final groups = <String, List<Trip>>{};
    for (final trip in trips) {
      final at = trip.startTime?.toLocal();
      final key = at == null ? '' : _day(at);
      (groups[key] ??= []).add(trip);
    }
    for (final list in groups.values) {
      list.sort(
        (a, b) =>
            (a.startTime ?? DateTime(0)).compareTo(b.startTime ?? DateTime(0)),
      );
    }
    final keys = groups.keys.toList()..sort((a, b) => b.compareTo(a));
    return [for (final key in keys) MapEntry(key, groups[key]!)];
  }

  double get distanceKm =>
      totals.value?.distanceKm ??
      trips.fold(0.0, (sum, trip) => sum + (trip.distanceKm ?? 0));

  /// Driving time in minutes.
  double get drivingMinutes {
    final hours = totals.value?.drivingHours;
    if (hours != null) {
      return hours * 60;
    }
    return trips.fold(0.0, (sum, trip) => sum + (trip.durationMinutes ?? 0));
  }

  Future<void> selectPeriod(TripPeriod next, {DateTimeRange? range}) async {
    if (offline.value) {
      return;
    }
    if (next == TripPeriod.custom) {
      if (range == null) {
        return;
      }
      customRange.value = range;
    }
    period.value = next;
    await load();
  }

  Future<void> load() async {
    final id = _vehicleId;
    if (id == null) {
      return;
    }
    final generation = ++_generation;
    status.value = trips.isEmpty ? ViewStatus.loading : ViewStatus.refreshing;
    failure.value = null;
    try {
      final result = await _repository.searchTrips(_query(0));
      if (generation != _generation) {
        return;
      }
      trips.assignAll(result.page.items);
      totals.value = result.totals;
      totalTrips.value = result.page.totalElements;
      hasMore.value = result.page.hasNext;
      _page = 0;
      offline.value = false;
      lastSync.value = _clock().toUtc();
      status.value = trips.isEmpty ? ViewStatus.empty : ViewStatus.success;
      await _saveCache();
    } on AppFailure catch (error) {
      if (generation != _generation) {
        return;
      }
      failure.value = error;
      offline.value =
          error.kind == FailureKind.network ||
          error.kind == FailureKind.timeout;
      status.value = trips.isEmpty ? ViewStatus.error : ViewStatus.success;
    }
  }

  Future<void> loadMore() async {
    if (!hasMore.value || loadingMore.value || offline.value) {
      return;
    }
    loadingMore.value = true;
    final generation = _generation;
    try {
      final result = await _repository.searchTrips(_query(_page + 1));
      if (generation != _generation) {
        return;
      }
      trips.addAll(result.page.items);
      hasMore.value = result.page.hasNext;
      _page++;
    } on AppFailure catch (error) {
      failure.value = error;
    } finally {
      loadingMore.value = false;
    }
  }

  TripQuery _query(int page) {
    final days = range;
    return TripQuery(
      from: days.from,
      to: days.to,
      vehicleId: _vehicleId,
      page: page,
      size: pageSize,
    );
  }

  static String _day(DateTime day) =>
      '${day.year}-${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  String? get _cacheKey {
    final user = _auth.current?.user;
    final id = _vehicleId;
    return user == null || id == null
        ? null
        : 'trips:${user.id}:${user.companyId ?? '-'}:$id';
  }

  void _restoreCache() {
    final key = _cacheKey;
    final entry = key == null ? null : _cache.read(key);
    if (entry == null) {
      return;
    }
    try {
      period.value = TripPeriod.values.byName(entry.data['period'] as String);
      trips.assignAll([
        for (final item in entry.data['trips'] as List)
          _tripFromJson(item as Map<String, dynamic>),
      ]);
      final t = entry.data['totals'];
      totals.value = t is Map<String, dynamic>
          ? TripTotals(
              distanceKm: (t['distanceKm'] as num?)?.toDouble(),
              drivingHours: (t['drivingHours'] as num?)?.toDouble(),
            )
          : null;
      totalTrips.value = entry.data['count'] as int? ?? trips.length;
      lastSync.value = entry.savedAt;
      status.value = trips.isEmpty ? ViewStatus.empty : ViewStatus.success;
    } on Object {
      // A cache of an older version: load fresh data instead.
    }
  }

  Future<void> _saveCache() async {
    final key = _cacheKey;
    if (key == null || period.value == TripPeriod.custom) {
      return;
    }
    await _cache.write(key, {
      'period': period.value.name,
      'count': totalTrips.value,
      'totals': totals.value == null
          ? null
          : {
              'distanceKm': totals.value!.distanceKm,
              'drivingHours': totals.value!.drivingHours,
            },
      'trips': [for (final trip in trips) _tripToJson(trip)],
    }, _clock().toUtc());
  }

  static Map<String, dynamic> _tripToJson(Trip trip) => {
    'id': trip.id,
    'tripNumber': trip.tripNumber,
    'vehicleId': trip.vehicleId,
    'vehiclePlate': trip.vehiclePlate,
    'driverName': trip.driverName,
    'status': trip.statusRaw,
    'startTime': trip.startTime?.toIso8601String(),
    'endTime': trip.endTime?.toIso8601String(),
    'distanceKm': trip.distanceKm,
    'durationMinutes': trip.durationMinutes,
    'maxSpeedKmh': trip.maxSpeedKmh,
    'stops': trip.stopCount,
  };

  static Trip _tripFromJson(Map<String, dynamic> json) {
    DateTime? date(String key) =>
        json[key] is String ? DateTime.tryParse(json[key] as String) : null;
    return Trip(
      id: json['id'] as String,
      tripNumber: json['tripNumber'] as String?,
      vehicleId: json['vehicleId'] as String? ?? '',
      vehiclePlate: json['vehiclePlate'] as String?,
      driverName: json['driverName'] as String?,
      status: TripStatus.fromRaw(json['status'] as String?),
      statusRaw: json['status'] as String?,
      startTime: date('startTime'),
      endTime: date('endTime'),
      distanceKm: (json['distanceKm'] as num?)?.toDouble(),
      durationMinutes: (json['durationMinutes'] as num?)?.toDouble(),
      maxSpeedKmh: (json['maxSpeedKmh'] as num?)?.toDouble(),
      stopCount: json['stops'] as int?,
      source: TripSource.reportService,
    );
  }
}
