import 'package:get/get.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/state/view_status.dart';
import '../../domain/entities/geofence.dart';
import '../../domain/repositories/geofence_repository.dart';

/// The geofence list with filters and paging. Results from an older request are dropped.
class GeofenceListController extends GetxController {
  GeofenceListController({GeofenceRepository? repository})
    : _injected = repository;

  static const int pageSize = 20;

  final GeofenceRepository? _injected;
  GeofenceRepository get _repository =>
      _injected ?? Get.find<GeofenceRepository>();

  final status = ViewStatus.idle.obs;
  final geofences = <Geofence>[].obs;
  final query = const GeofenceQuery(size: pageSize).obs;
  final totalElements = 0.obs;
  final hasMore = false.obs;
  final isLoadingMore = false.obs;
  final failure = Rxn<AppFailure>();

  int _generation = 0;

  Future<void> loadGeofences() => _load(query.value.copyWith(page: 0));

  /// Reloads the first page. Named `reload` because `GetxController.refresh()` is GetX's own method.
  Future<void> reload() => _load(query.value.copyWith(page: 0));

  Future<void> applyFilters(GeofenceQuery next) =>
      _load(next.copyWith(page: 0));

  Future<void> loadNextPage() async {
    if (!hasMore.value ||
        isLoadingMore.value ||
        status.value == ViewStatus.loading) {
      return;
    }
    isLoadingMore.value = true;
    final generation = _generation;
    final nextPage = query.value.page + 1;
    try {
      final result = await _repository.listGeofences(
        query.value.copyWith(page: nextPage),
      );
      if (generation != _generation) {
        return;
      }
      query.value = query.value.copyWith(page: nextPage);
      geofences.addAll(result.items);
      hasMore.value = result.hasNext;
      totalElements.value = result.totalElements;
    } on AppFailure catch (error) {
      if (generation == _generation) {
        failure.value = error;
      }
    } finally {
      isLoadingMore.value = false;
    }
  }

  Future<void> _load(GeofenceQuery next) async {
    final generation = ++_generation;
    query.value = next;
    status.value = geofences.isEmpty
        ? ViewStatus.loading
        : ViewStatus.refreshing;
    failure.value = null;
    try {
      final result = await _repository.listGeofences(next);
      if (generation != _generation) {
        return;
      }
      geofences.assignAll(result.items);
      hasMore.value = result.hasNext;
      totalElements.value = result.totalElements;
      status.value = geofences.isEmpty ? ViewStatus.empty : ViewStatus.success;
    } on AppFailure catch (error) {
      if (generation != _generation) {
        return;
      }
      failure.value = error;
      status.value = ViewStatus.error;
    }
  }
}

/// One geofence with its rules, assignments and recent events. Each section has its own failure, so one failing
/// section does not hide the others.
class GeofenceDetailsController extends GetxController {
  GeofenceDetailsController({GeofenceRepository? repository})
    : _injected = repository;

  final GeofenceRepository? _injected;
  GeofenceRepository get _repository =>
      _injected ?? Get.find<GeofenceRepository>();

  final status = ViewStatus.idle.obs;
  final geofence = Rxn<Geofence>();
  final failure = Rxn<AppFailure>();

  final rules = <GeofenceRule>[].obs;
  final rulesFailure = Rxn<AppFailure>();

  final assignments = <GeofenceAssignment>[].obs;
  final assignmentsFailure = Rxn<AppFailure>();

  final events = <GeofenceEvent>[].obs;
  final eventsStatus = ViewStatus.idle.obs;
  final eventsFailure = Rxn<AppFailure>();

  String? _geofenceId;

  Future<void> loadGeofence(String id) async {
    _geofenceId = id;
    status.value = ViewStatus.loading;
    failure.value = null;
    try {
      geofence.value = await _repository.getGeofence(id);
      status.value = ViewStatus.success;
    } on AppFailure catch (error) {
      failure.value = error;
      status.value = ViewStatus.error;
    }
    await Future.wait([loadRules(), loadAssignments(), loadEvents()]);
  }

  Future<void> loadRules({bool includeArchived = false}) async {
    final id = _geofenceId;
    if (id == null) {
      return;
    }
    rulesFailure.value = null;
    try {
      rules.assignAll(
        await _repository.getRules(id, includeArchived: includeArchived),
      );
    } on AppFailure catch (error) {
      rulesFailure.value = error;
    }
  }

  Future<void> loadAssignments({bool includeRemoved = false}) async {
    final id = _geofenceId;
    if (id == null) {
      return;
    }
    assignmentsFailure.value = null;
    try {
      assignments.assignAll(
        await _repository.getAssignments(id, includeRemoved: includeRemoved),
      );
    } on AppFailure catch (error) {
      assignmentsFailure.value = error;
    }
  }

  /// Recent events of this geofence (or of [query] when given).
  Future<void> loadEvents({GeofenceEventQuery? query}) async {
    final id = _geofenceId;
    if (id == null) {
      return;
    }
    eventsStatus.value = ViewStatus.loading;
    eventsFailure.value = null;
    try {
      final page = await _repository.searchEvents(
        query ?? GeofenceEventQuery(geofenceId: id, size: 20),
      );
      events.assignAll(page.items);
      eventsStatus.value = events.isEmpty
          ? ViewStatus.empty
          : ViewStatus.success;
    } on AppFailure catch (error) {
      eventsFailure.value = error;
      eventsStatus.value = ViewStatus.error;
    }
  }
}
