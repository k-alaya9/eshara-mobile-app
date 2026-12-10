import 'package:get/get.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/state/view_status.dart';
import '../../domain/entities/trip.dart';
import '../../domain/repositories/trip_repository.dart';

/// One trip: its record, route, stops and timeline. Each section has its own status, so a slow route does not hide
/// the trip record.
class TripDetailsController extends GetxController {
  TripDetailsController({TripRepository? repository}) : _injected = repository;

  final TripRepository? _injected;
  TripRepository get _repository => _injected ?? Get.find<TripRepository>();

  final status = ViewStatus.idle.obs;
  final trip = Rxn<Trip>();
  final failure = Rxn<AppFailure>();

  final routeStatus = ViewStatus.idle.obs;
  final route = <RoutePoint>[].obs;
  final routeFailure = Rxn<AppFailure>();

  final stops = <TripStop>[].obs;
  final timeline = <TripEvent>[].obs;
  final sectionFailure = Rxn<AppFailure>();

  String? _tripId;

  /// Loads the trip record. The route, stops and timeline are loaded by their own methods.
  Future<void> loadTripDetails(String id) async {
    _tripId = id;
    status.value = ViewStatus.loading;
    failure.value = null;
    try {
      trip.value = await _repository.getTrip(id);
      status.value = ViewStatus.success;
    } on AppFailure catch (error) {
      failure.value = error;
      status.value = ViewStatus.error;
    }
  }

  Future<void> loadRoute({
    int intervalSeconds = 10,
    int limit = 2000,
    String? from,
    String? to,
  }) async {
    final id = _tripId;
    if (id == null) {
      return;
    }
    routeStatus.value = ViewStatus.loading;
    routeFailure.value = null;
    try {
      final points = await _repository.getRoute(
        id,
        intervalSeconds: intervalSeconds,
        limit: limit,
        from: from,
        to: to,
      );
      route.assignAll(points);
      routeStatus.value = points.isEmpty
          ? ViewStatus.empty
          : ViewStatus.success;
    } on AppFailure catch (error) {
      routeFailure.value = error;
      routeStatus.value = ViewStatus.error;
    }
  }

  Future<void> loadStopsAndTimeline() async {
    final id = _tripId;
    if (id == null) {
      return;
    }
    sectionFailure.value = null;
    try {
      final loadedStops = await _repository.getStops(id);
      final events = await _repository.getTimeline(id);
      stops.assignAll(loadedStops);
      timeline.assignAll(events.items);
    } on AppFailure catch (error) {
      sectionFailure.value = error;
    }
  }
}
