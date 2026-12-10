import 'package:get/get.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/state/view_status.dart';
import '../../domain/entities/dashboard.dart';
import '../../domain/repositories/dashboard_repository.dart';

/// Home dashboard. Each section loads and fails on its own, so one slow service does not blank the whole page.
class DashboardController extends GetxController {
  DashboardController({DashboardRepository? repository})
    : _injected = repository;

  final DashboardRepository? _injected;
  DashboardRepository get _repository =>
      _injected ?? Get.find<DashboardRepository>();

  final summaryStatus = ViewStatus.idle.obs;
  final summary = Rxn<DashboardSummary>();
  final summaryFailure = Rxn<AppFailure>();

  /// The period currently shown: `today`, `7d` or `30d`.
  final period = 'today'.obs;

  final alertsStatus = ViewStatus.idle.obs;
  final alertsPerDay = <DailyAlertCount>[].obs;
  final alertsFailure = Rxn<AppFailure>();

  final offlineStatus = ViewStatus.idle.obs;
  final offlineVehicles = <OfflineVehicle>[].obs;
  final offlineFailure = Rxn<AppFailure>();

  final documentsStatus = ViewStatus.idle.obs;
  final expiringDocuments = <ExpiringDocument>[].obs;
  final documentsFailure = Rxn<AppFailure>();

  /// The time of the last successful summary load, in UTC.
  final lastUpdatedAt = Rxn<DateTime>();

  /// Loads every section. Each section reports its own status.
  Future<void> loadAll() => Future.wait([
    loadSummary(),
    loadAlertsPerDay(),
    loadOffline(),
    loadExpiringDocuments(),
  ]);

  Future<void> loadSummary({String? newPeriod}) async {
    if (newPeriod != null) {
      period.value = newPeriod;
    }
    summaryStatus.value = summary.value == null
        ? ViewStatus.loading
        : ViewStatus.refreshing;
    summaryFailure.value = null;
    try {
      summary.value = await _repository.getSummary(period: period.value);
      lastUpdatedAt.value = DateTime.now().toUtc();
      summaryStatus.value = ViewStatus.success;
    } on AppFailure catch (error) {
      summaryFailure.value = error;
      summaryStatus.value = ViewStatus.error;
    }
  }

  Future<void> loadAlertsPerDay() async {
    alertsStatus.value = ViewStatus.loading;
    alertsFailure.value = null;
    try {
      final days = await _repository.getAlertsPerDay();
      alertsPerDay.assignAll(days);
      alertsStatus.value = days.isEmpty ? ViewStatus.empty : ViewStatus.success;
    } on AppFailure catch (error) {
      alertsFailure.value = error;
      alertsStatus.value = ViewStatus.error;
    }
  }

  Future<void> loadOffline({int limit = 10}) async {
    offlineStatus.value = ViewStatus.loading;
    offlineFailure.value = null;
    try {
      final vehicles = await _repository.getOfflineVehicles(limit: limit);
      offlineVehicles.assignAll(vehicles);
      offlineStatus.value = vehicles.isEmpty
          ? ViewStatus.empty
          : ViewStatus.success;
    } on AppFailure catch (error) {
      offlineFailure.value = error;
      offlineStatus.value = ViewStatus.error;
    }
  }

  Future<void> loadExpiringDocuments({
    int withinDays = 30,
    int limit = 10,
  }) async {
    documentsStatus.value = ViewStatus.loading;
    documentsFailure.value = null;
    try {
      final documents = await _repository.getExpiringDocuments(
        withinDays: withinDays,
        limit: limit,
      );
      expiringDocuments.assignAll(documents);
      documentsStatus.value = documents.isEmpty
          ? ViewStatus.empty
          : ViewStatus.success;
    } on AppFailure catch (error) {
      documentsFailure.value = error;
      documentsStatus.value = ViewStatus.error;
    }
  }
}
