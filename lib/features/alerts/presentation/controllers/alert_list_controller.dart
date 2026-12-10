import 'package:get/get.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/state/view_status.dart';
import '../../domain/entities/alert.dart';
import '../../domain/repositories/alert_repository.dart';

/// Alert occurrences with filters and paging. Results from an older request are dropped, as in the vehicle list.
class AlertListController extends GetxController {
  AlertListController({AlertRepository? repository}) : _injected = repository;

  static const int pageSize = 20;

  final AlertRepository? _injected;
  AlertRepository get _repository => _injected ?? Get.find<AlertRepository>();

  final status = ViewStatus.idle.obs;
  final alerts = <AlertOccurrence>[].obs;
  final query = const AlertQuery(size: pageSize).obs;
  final totalElements = 0.obs;
  final hasMore = false.obs;
  final isLoadingMore = false.obs;
  final failure = Rxn<AppFailure>();

  int _generation = 0;

  Future<void> loadAlerts() => _load(query.value.copyWith(page: 0));

  /// Reloads the first page. Named `reload` because `GetxController.refresh()` is GetX's own method.
  Future<void> reload() => _load(query.value.copyWith(page: 0));

  /// Replaces the filters. Pass a whole [AlertQuery]: fields left null are cleared.
  Future<void> applyFilters(AlertQuery next) => _load(next.copyWith(page: 0));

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
      final result = await _repository.listAlerts(
        query.value.copyWith(page: nextPage),
      );
      if (generation != _generation) {
        return;
      }
      query.value = query.value.copyWith(page: nextPage);
      alerts.addAll(result.items);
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

  Future<void> _load(AlertQuery next) async {
    final generation = ++_generation;
    query.value = next;
    status.value = alerts.isEmpty ? ViewStatus.loading : ViewStatus.refreshing;
    failure.value = null;
    try {
      final result = await _repository.listAlerts(next);
      if (generation != _generation) {
        return;
      }
      alerts.assignAll(result.items);
      hasMore.value = result.hasNext;
      totalElements.value = result.totalElements;
      status.value = alerts.isEmpty ? ViewStatus.empty : ViewStatus.success;
    } on AppFailure catch (error) {
      if (generation != _generation) {
        return;
      }
      failure.value = error;
      status.value = ViewStatus.error;
    }
  }
}
