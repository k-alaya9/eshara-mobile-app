import 'dart:async';

import 'package:get/get.dart';

import '../../../../core/cache/cache_store.dart';
import '../../../../core/connectivity/connectivity_service.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/state/view_status.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/models/alert_dto.dart';
import '../../domain/entities/alert.dart';
import '../../domain/repositories/alert_repository.dart';
import 'alerts_feed_controller.dart';

/// The alerts of one vehicle (M10 link → M14 filtered on the vehicle): the last 30 days, newest first, 30 at a time.
///
/// - The server does the filtering (`vehicleId` on the alert list), so the list is the same one the alerts tab would
///   show for that vehicle.
/// - «Read» is the user's own state kept by [AlertsFeedController] (per user and company, on this device); this screen
///   reads and writes it through that controller, so an alert opened here is read in the tab too.
/// - The first page is cached per vehicle for offline use with its time. There is no polling here: the tab polls, and
///   this screen is read again on pull to refresh and when the network comes back.
class VehicleAlertsController extends GetxController {
  VehicleAlertsController({
    AlertRepository? repository,
    AuthController? auth,
    CacheStore? cache,
    ConnectivityService? connectivity,
    AlertsFeedController? feed,
    DateTime Function()? clock,
    this.initialVehicleId,
  }) : _injectedRepository = repository,
       _injectedAuth = auth,
       _injectedCache = cache,
       _injectedConnectivity = connectivity,
       _injectedFeed = feed,
       _clock = clock ?? DateTime.now;

  static const pageSize = 30;
  static const window = Duration(days: 30);

  /// The vehicle; when null it comes from the route argument.
  final String? initialVehicleId;

  final AlertRepository? _injectedRepository;
  final AuthController? _injectedAuth;
  final CacheStore? _injectedCache;
  final ConnectivityService? _injectedConnectivity;
  final AlertsFeedController? _injectedFeed;
  final DateTime Function() _clock;
  late String? _vehicleId = initialVehicleId;

  AlertRepository get _repository =>
      _injectedRepository ?? Get.find<AlertRepository>();
  AuthController get _auth => _injectedAuth ?? Get.find<AuthController>();
  CacheStore get _cache => _injectedCache ?? Get.find<CacheStore>();
  ConnectivityService get _connectivity =>
      _injectedConnectivity ?? Get.find<ConnectivityService>();

  /// The alerts tab's controller: it owns the read state and the type names.
  AlertsFeedController get feed =>
      _injectedFeed ?? Get.find<AlertsFeedController>();

  final items = <AlertOccurrence>[].obs;
  final status = ViewStatus.idle.obs;
  final failure = Rxn<AppFailure>();
  final lastSync = Rxn<DateTime>();
  final offline = false.obs;
  final hasMore = false.obs;
  final loadingMore = false.obs;
  final tab = AlertTab.all.obs;

  int _page = 0;
  Future<void>? _inFlight;
  Worker? _onlineWorker;

  String? get vehicleId => _vehicleId;

  String? get _scope {
    final user = _auth.current?.user;
    return user == null ? null : '${user.id}:${user.companyId ?? '-'}';
  }

  String? get _cacheKey {
    final scope = _scope;
    final id = _vehicleId;
    return scope == null || id == null ? null : 'alerts.vehicle:$scope:$id';
  }

  int get unreadCount => items.where(feed.isUnread).length;

  int get criticalCount => items.where(_isCritical).length;

  /// The alerts of the current tab.
  List<AlertOccurrence> get visible => switch (tab.value) {
    AlertTab.all => items,
    AlertTab.critical => items.where(_isCritical).toList(),
    AlertTab.unread => items.where(feed.isUnread).toList(),
  };

  static bool _isCritical(AlertOccurrence alert) =>
      alert.severity?.toUpperCase() == 'CRITICAL';

  @override
  void onInit() {
    super.onInit();
    final argument = Get.arguments;
    if (_vehicleId == null && argument is String && argument.isNotEmpty) {
      _vehicleId = argument;
    }
    _restoreCache();
    offline.value = !_connectivity.online.value;
    _onlineWorker = ever<bool>(_connectivity.online, (online) {
      offline.value = !online;
      if (online) {
        unawaited(load());
      }
    });
    unawaited(load());
  }

  @override
  void onClose() {
    _onlineWorker?.dispose();
    super.onClose();
  }

  /// Reads the first page again (open, pull to refresh, back online). A call during a load waits for it.
  Future<void> load() =>
      _inFlight ??= _load().whenComplete(() => _inFlight = null);

  Future<void> _load() async {
    if (_vehicleId == null) {
      status.value = ViewStatus.error;
      return;
    }
    status.value = items.isEmpty ? ViewStatus.loading : ViewStatus.refreshing;
    try {
      unawaited(feed.loadTypeNames());
      final page = await _repository.listAlerts(_query(0));
      items.assignAll(page.items);
      _page = 0;
      hasMore.value = page.hasNext;
      final now = _clock().toUtc();
      lastSync.value = now;
      offline.value = false;
      failure.value = null;
      status.value = items.isEmpty ? ViewStatus.empty : ViewStatus.success;
      await _saveCache(now);
    } on AppFailure catch (error) {
      offline.value =
          error.kind == FailureKind.network ||
          error.kind == FailureKind.timeout;
      failure.value = error;
      status.value = items.isEmpty ? ViewStatus.error : ViewStatus.success;
    }
  }

  Future<void> loadMore() async {
    if (!hasMore.value || loadingMore.value || offline.value) {
      return;
    }
    loadingMore.value = true;
    try {
      final page = await _repository.listAlerts(_query(_page + 1));
      final known = {for (final alert in items) alert.id};
      items.addAll(page.items.where((a) => !known.contains(a.id)));
      _page++;
      hasMore.value = page.hasNext;
    } on AppFailure catch (error) {
      failure.value = error;
    } finally {
      loadingMore.value = false;
    }
  }

  AlertQuery _query(int page) => AlertQuery(
    vehicleId: _vehicleId,
    from: _clock().toUtc().subtract(window).toIso8601String(),
    page: page,
    size: pageSize,
  );

  void _restoreCache() {
    final key = _cacheKey;
    final cached = key == null ? null : _cache.read(key);
    if (cached == null) {
      return;
    }
    try {
      items.assignAll([
        for (final json in cached.data['items'] as List)
          AlertOccurrenceDto.fromJson(json as Map<String, dynamic>).toEntity(),
      ]);
      lastSync.value = cached.savedAt;
      status.value = items.isEmpty ? ViewStatus.empty : ViewStatus.success;
    } on Object {
      // An older cache: load fresh data instead.
    }
  }

  Future<void> _saveCache(DateTime at) async {
    final key = _cacheKey;
    if (key == null) {
      return;
    }
    await _cache.write(key, {
      'items': [
        for (final alert in items.take(pageSize))
          AlertsFeedController.occurrenceToJson(alert),
      ],
    }, at);
  }
}
