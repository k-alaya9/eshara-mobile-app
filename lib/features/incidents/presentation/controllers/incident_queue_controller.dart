import 'dart:async';

import 'package:get/get.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/state/view_status.dart';
import '../../domain/entities/incident.dart';
import '../../domain/repositories/incident_repository.dart';

/// The incident queue: filters, paging, and claiming an incident from the list.
class IncidentQueueController extends GetxController {
  IncidentQueueController({IncidentRepository? repository})
    : _injected = repository;

  static const int pageSize = 20;

  final IncidentRepository? _injected;
  IncidentRepository get _repository =>
      _injected ?? Get.find<IncidentRepository>();

  final status = ViewStatus.idle.obs;
  final incidents = <Incident>[].obs;
  final query = const IncidentQuery(size: pageSize).obs;
  final totalElements = 0.obs;
  final hasMore = false.obs;
  final isLoadingMore = false.obs;
  final failure = Rxn<AppFailure>();

  /// The incident id being claimed, so the list can disable that row.
  final claimingId = Rxn<String>();

  int _generation = 0;

  Future<void> loadQueue() => _load(query.value.copyWith(page: 0));

  /// Reloads the first page. Named `reload` because `GetxController.refresh()` is GetX's own method.
  Future<void> reload() => _load(query.value.copyWith(page: 0));

  Future<void> applyFilters(IncidentQuery next) =>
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
      final result = await _repository.listIncidents(
        query.value.copyWith(page: nextPage),
      );
      if (generation != _generation) {
        return;
      }
      query.value = query.value.copyWith(page: nextPage);
      incidents.addAll(result.items);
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

  /// Claims an incident for the signed-in user. The server answers 409 `INCIDENT_ALREADY_CLAIMED` when someone else
  /// got there first; the queue is refreshed so the row shows the current owner.
  Future<Incident?> claim(String id) async {
    if (claimingId.value != null) {
      return null;
    }
    claimingId.value = id;
    failure.value = null;
    try {
      final claimed = await _repository.claimIncident(id);
      _replace(claimed);
      return claimed;
    } on AppFailure catch (error) {
      failure.value = error;
      if (error.kind == FailureKind.conflict) {
        unawaited(reload());
      }
      return null;
    } finally {
      claimingId.value = null;
    }
  }

  void _replace(Incident updated) {
    final index = incidents.indexWhere((item) => item.id == updated.id);
    if (index >= 0) {
      incidents[index] = updated;
    }
  }

  Future<void> _load(IncidentQuery next) async {
    final generation = ++_generation;
    query.value = next;
    status.value = incidents.isEmpty
        ? ViewStatus.loading
        : ViewStatus.refreshing;
    failure.value = null;
    try {
      final result = await _repository.listIncidents(next);
      if (generation != _generation) {
        return;
      }
      incidents.assignAll(result.items);
      hasMore.value = result.hasNext;
      totalElements.value = result.totalElements;
      status.value = incidents.isEmpty ? ViewStatus.empty : ViewStatus.success;
    } on AppFailure catch (error) {
      if (generation != _generation) {
        return;
      }
      failure.value = error;
      status.value = ViewStatus.error;
    }
  }
}
