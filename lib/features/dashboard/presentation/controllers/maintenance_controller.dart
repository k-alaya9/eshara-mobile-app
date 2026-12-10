import 'package:get/get.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/state/view_status.dart';
import '../../domain/entities/dashboard.dart';
import '../../domain/repositories/dashboard_repository.dart';

/// Maintenance: what is due now, and the log of maintenance records for a period.
///
/// The backend has no maintenance-schedule CRUD in the contract, so this controller only reads. It does not offer
/// to create or edit schedules, and it does not use maintenance costs as a substitute for scheduled maintenance.
class MaintenanceController extends GetxController {
  MaintenanceController({DashboardRepository? repository})
    : _injected = repository;

  /// The log covers at most 366 days, so the default window stays well inside that.
  static const int defaultWindowDays = 30;

  final DashboardRepository? _injected;
  DashboardRepository get _repository =>
      _injected ?? Get.find<DashboardRepository>();

  final dueStatus = ViewStatus.idle.obs;
  final dueItems = <MaintenanceDueItem>[].obs;
  final dueFailure = Rxn<AppFailure>();

  final logStatus = ViewStatus.idle.obs;
  final logEntries = <MaintenanceLogEntry>[].obs;
  final logFailure = Rxn<AppFailure>();
  final logFrom = Rxn<DateTime>();
  final logTo = Rxn<DateTime>();
  final logHasMore = false.obs;

  int _logPage = 0;
  int _generation = 0;

  Future<void> loadDue({int limit = 10}) async {
    dueStatus.value = ViewStatus.loading;
    dueFailure.value = null;
    try {
      final items = await _repository.getMaintenanceDue(limit: limit);
      dueItems.assignAll(items);
      dueStatus.value = items.isEmpty ? ViewStatus.empty : ViewStatus.success;
    } on AppFailure catch (error) {
      dueFailure.value = error;
      dueStatus.value = ViewStatus.error;
    }
  }

  /// Loads the log for [from]..[to] (both inclusive, days). Defaults to the last [defaultWindowDays] days.
  Future<void> loadLog({DateTime? from, DateTime? to}) async {
    final end = _day(to ?? DateTime.now());
    final start = _day(
      from ?? end.subtract(const Duration(days: defaultWindowDays)),
    );
    if (start.isAfter(end)) {
      logFailure.value = const AppFailure(
        kind: FailureKind.validation,
        message: 'The start date is after the end date.',
      );
      logStatus.value = ViewStatus.error;
      return;
    }
    logFrom.value = start;
    logTo.value = end;
    _logPage = 0;
    await _fetchLogPage(replace: true);
  }

  Future<void> loadNextLogPage() async {
    if (!logHasMore.value || logStatus.value == ViewStatus.loading) {
      return;
    }
    _logPage++;
    await _fetchLogPage(replace: false);
  }

  Future<void> _fetchLogPage({required bool replace}) async {
    final generation = ++_generation;
    logStatus.value = replace && logEntries.isEmpty
        ? ViewStatus.loading
        : ViewStatus.refreshing;
    logFailure.value = null;
    try {
      final page = await _repository.getMaintenanceLog(
        from: _isoDay(logFrom.value!),
        to: _isoDay(logTo.value!),
        page: _logPage,
      );
      if (generation != _generation) {
        return;
      }
      if (replace) {
        logEntries.assignAll(page.items);
      } else {
        logEntries.addAll(page.items);
      }
      logHasMore.value = page.hasNext;
      logStatus.value = logEntries.isEmpty
          ? ViewStatus.empty
          : ViewStatus.success;
    } on AppFailure catch (error) {
      if (generation != _generation) {
        return;
      }
      logFailure.value = error;
      logStatus.value = ViewStatus.error;
    }
  }

  static DateTime _day(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static String _isoDay(DateTime value) {
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year.toString().padLeft(4, '0')}-$month-$day';
  }
}
