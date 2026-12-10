import 'package:get/get.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/network/json_reader.dart';
import '../../../../core/state/view_status.dart';
import '../../domain/entities/vehicle.dart';
import '../../domain/repositories/vehicle_repository.dart';

/// The vehicle list: filtering, searching, paging and refresh.
///
/// Every load gets a generation number. A response that arrives after a newer request was started is dropped, so a
/// slow old search can never overwrite the results of the current one.
class VehicleListController extends GetxController {
  VehicleListController({VehicleRepository? repository})
    : _injected = repository;

  static const int pageSize = 20;

  /// Shorter search text is not sent: the gateway answers 400 for it in practice, and it matches too much.
  static const int minSearchLength = 2;

  final VehicleRepository? _injected;
  VehicleRepository get _repository =>
      _injected ?? Get.find<VehicleRepository>();

  final status = ViewStatus.idle.obs;
  final vehicles = <Vehicle>[].obs;
  final query = const VehicleQuery(size: pageSize).obs;
  final totalElements = 0.obs;
  final hasMore = false.obs;
  final isLoadingMore = false.obs;
  final failure = Rxn<AppFailure>();

  /// When the list was last loaded successfully, in UTC.
  final lastLoadedAt = Rxn<DateTime>();

  int _generation = 0;

  /// Loads the first page with the current filters.
  Future<void> loadVehicles() =>
      _load(query.value.copyWith(page: 0), refreshing: vehicles.isNotEmpty);

  /// Pulls the first page again, keeping the list on screen while it loads.
  /// Pulls the first page again. The name avoids `GetxController.refresh()`, which GetX calls on its own.
  Future<void> reload() =>
      _load(query.value.copyWith(page: 0), refreshing: true);

  Future<void> searchVehicles(String text) {
    final trimmed = text.trim();
    final term = trimmed.length < minSearchLength ? null : trimmed;
    return _load(query.value.copyWith(text: term, page: 0), refreshing: false);
  }

  /// Replaces the filters. Null fields clear that filter.
  Future<void> applyFilters(VehicleQuery next) =>
      _load(next.copyWith(page: 0), refreshing: false);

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
      final result = await _repository.searchVehicles(
        query.value.copyWith(page: nextPage),
      );
      if (generation != _generation) {
        return;
      }
      query.value = query.value.copyWith(page: nextPage);
      vehicles.addAll(result.items);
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

  Future<void> _load(VehicleQuery next, {required bool refreshing}) async {
    final generation = ++_generation;
    query.value = next;
    status.value = refreshing ? ViewStatus.refreshing : ViewStatus.loading;
    failure.value = null;
    try {
      final result = await _repository.searchVehicles(next);
      if (generation != _generation) {
        return;
      }
      vehicles.assignAll(result.items);
      hasMore.value = result.hasNext;
      totalElements.value = result.totalElements;
      lastLoadedAt.value = DateTime.now().toUtc();
      status.value = vehicles.isEmpty ? ViewStatus.empty : ViewStatus.success;
    } on AppFailure catch (error) {
      if (generation != _generation) {
        return;
      }
      failure.value = error;
      status.value = ViewStatus.error;
    }
  }

  /// Exposed for tests of paging state; the page the list currently shows.
  int get currentPage =>
      JsonReader.integer({'page': query.value.page}, 'page') ?? 0;
}
