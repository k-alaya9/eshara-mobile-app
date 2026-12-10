import 'package:get/get.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/state/view_status.dart';
import '../../domain/entities/trip.dart';
import '../../domain/repositories/trip_repository.dart';

/// Trip history with filters, paging and the source of the data.
class TripListController extends GetxController {
  TripListController({TripRepository? repository}) : _injected = repository;

  static const int pageSize = 20;

  final TripRepository? _injected;
  TripRepository get _repository => _injected ?? Get.find<TripRepository>();

  final status = ViewStatus.idle.obs;
  final trips = <Trip>[].obs;
  final query = TripQuery(from: _today(), size: pageSize).obs;
  final totalElements = 0.obs;
  final hasMore = false.obs;
  final isLoadingMore = false.obs;

  /// Which service answered the current list. The report service has fewer fields, so the UI says so.
  final source = Rxn<TripSource>();
  final failure = Rxn<AppFailure>();

  int _generation = 0;

  /// Loads the first page for the current filters.
  Future<void> loadTrips() => _load(query.value.copyWith(page: 0));

  /// Replaces the filters and reloads from the first page.
  Future<void> applyFilters(TripQuery next) => _load(next.copyWith(page: 0));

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
      final result = await _repository.searchTrips(
        query.value.copyWith(page: nextPage),
      );
      if (generation != _generation) {
        return;
      }
      query.value = query.value.copyWith(page: nextPage);
      trips.addAll(result.page.items);
      hasMore.value = result.page.hasNext;
      totalElements.value = result.page.totalElements;
    } on AppFailure catch (error) {
      if (generation == _generation) {
        failure.value = error;
      }
    } finally {
      isLoadingMore.value = false;
    }
  }

  Future<void> _load(TripQuery next) async {
    final generation = ++_generation;
    query.value = next;
    status.value = trips.isEmpty ? ViewStatus.loading : ViewStatus.refreshing;
    failure.value = null;
    try {
      final result = await _repository.searchTrips(next);
      if (generation != _generation) {
        return;
      }
      trips.assignAll(result.page.items);
      hasMore.value = result.page.hasNext;
      totalElements.value = result.page.totalElements;
      source.value = result.source;
      status.value = trips.isEmpty ? ViewStatus.empty : ViewStatus.success;
    } on AppFailure catch (error) {
      if (generation != _generation) {
        return;
      }
      failure.value = error;
      status.value = ViewStatus.error;
    }
  }

  static String _today() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }
}
