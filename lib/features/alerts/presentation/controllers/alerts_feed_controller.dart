import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../../core/cache/cache_store.dart';
import '../../../../core/connectivity/connectivity_service.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/state/view_status.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/models/alert_dto.dart';
import '../../domain/entities/alert.dart';
import '../../domain/repositories/alert_repository.dart';

enum AlertTab { all, critical, unread }

/// The alerts tab (M14): the company's alerts of the last 30 days, newest first, 30 at a time.
///
/// - The tabs filter locally (M14): all, critical, unread.
/// - «Read» is the user's own and never changes the alert (M14 rule 1). The backend has no per-user read state, so it
///   is kept on this device, per user and company: the alerts opened, and a «read everything before» time for «mark
///   all as read» (docs/QUESTIONS.md).
/// - The backend pushes no alert events (REALTIME_CONTRACT §8): while the tab is open and the app is in the
///   foreground the first page is read again every [pollInterval], and new alerts are added on top, marked as new.
/// - The first page is cached for offline use with its time.
class AlertsFeedController extends GetxController with WidgetsBindingObserver {
  AlertsFeedController({
    AlertRepository? repository,
    AuthController? auth,
    CacheStore? cache,
    ConnectivityService? connectivity,
    DateTime Function()? clock,
    this.pollInterval = const Duration(seconds: 15),
  }) : _injectedRepository = repository,
       _injectedAuth = auth,
       _injectedCache = cache,
       _injectedConnectivity = connectivity,
       _clock = clock ?? DateTime.now;

  static const pageSize = 30;
  static const window = Duration(days: 30);

  final Duration pollInterval;
  final AlertRepository? _injectedRepository;
  final AuthController? _injectedAuth;
  final CacheStore? _injectedCache;
  final ConnectivityService? _injectedConnectivity;
  final DateTime Function() _clock;

  AlertRepository get _repository =>
      _injectedRepository ?? Get.find<AlertRepository>();
  AuthController get _auth => _injectedAuth ?? Get.find<AuthController>();
  CacheStore get _cache => _injectedCache ?? Get.find<CacheStore>();
  ConnectivityService get _connectivity =>
      _injectedConnectivity ?? Get.find<ConnectivityService>();

  final items = <AlertOccurrence>[].obs;
  final status = ViewStatus.idle.obs;
  final failure = Rxn<AppFailure>();
  final lastSync = Rxn<DateTime>();
  final offline = false.obs;
  final hasMore = false.obs;
  final loadingMore = false.obs;
  final tab = AlertTab.all.obs;

  /// Alerts that arrived while the tab was open; shown with a light highlight.
  final freshIds = <String>{}.obs;

  /// The user's read state on this device.
  final readIds = <String>{}.obs;
  final readBefore = Rxn<DateTime>();

  /// Names from the alert type catalogue, by code.
  final typeNames = <String, String>{}.obs;

  Timer? _poll;
  bool _active = false;
  bool _foreground = true;
  int _page = 0;
  Future<void>? _inFlight;
  Worker? _onlineWorker;

  String? get _scope {
    final user = _auth.current?.user;
    return user == null ? null : '${user.id}:${user.companyId ?? '-'}';
  }

  bool isUnread(AlertOccurrence alert) {
    if (readIds.contains(alert.id)) {
      return false;
    }
    final before = readBefore.value;
    final at = alert.detectedAt;
    return before == null || at == null || at.isAfter(before);
  }

  int get unreadCount => items.where(isUnread).length;

  int get criticalCount => items.where(_isCritical).length;

  /// The alerts of the current tab.
  List<AlertOccurrence> get visible => switch (tab.value) {
    AlertTab.all => items,
    AlertTab.critical => items.where(_isCritical).toList(),
    AlertTab.unread => items.where(isUnread).toList(),
  };

  static bool _isCritical(AlertOccurrence alert) =>
      alert.severity?.toUpperCase() == 'CRITICAL';

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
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
    WidgetsBinding.instance.removeObserver(this);
    _poll?.cancel();
    _onlineWorker?.dispose();
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _updatePolling();
    if (_foreground && _active) {
      unawaited(load());
    }
  }

  /// The alerts tab became visible or hidden: polling runs only while it is shown.
  void setActive(bool active) {
    if (active == _active) {
      return;
    }
    _active = active;
    if (!active) {
      freshIds.clear();
    }
    _updatePolling();
  }

  /// Reads the first page again (pull to refresh, back online). A call during a load waits for it.
  Future<void> load() =>
      _inFlight ??= _load(poll: false).whenComplete(() => _inFlight = null);

  Future<void> _load({required bool poll}) async {
    if (!poll) {
      status.value = items.isEmpty ? ViewStatus.loading : ViewStatus.refreshing;
    }
    try {
      unawaited(loadTypeNames());
      final page = await _repository.listAlerts(_query(0));
      final known = {for (final alert in items) alert.id};
      if (poll || items.isNotEmpty) {
        freshIds.addAll(
          page.items.map((a) => a.id).where((id) => !known.contains(id)),
        );
      }
      if (poll && _page > 0) {
        // Keep the pages already scrolled: new alerts go on top, known ones are replaced in place.
        final fresh = {for (final alert in page.items) alert.id: alert};
        final merged = [
          for (final alert in page.items)
            if (!known.contains(alert.id)) alert,
          for (final alert in items) fresh[alert.id] ?? alert,
        ];
        items.assignAll(merged);
      } else {
        items.assignAll(page.items);
        _page = 0;
        hasMore.value = page.hasNext;
      }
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
      if (!poll) {
        failure.value = error;
      }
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

  /// Opening an alert marks it read for this user (M14).
  Future<void> markRead(String id) async {
    if (readIds.add(id)) {
      freshIds.remove(id);
      await _saveReadState();
    }
  }

  /// Everything up to now becomes read, and the badge goes to zero (M14).
  Future<void> markAllRead() async {
    readBefore.value = _clock().toUtc();
    readIds.clear();
    freshIds.clear();
    await _saveReadState();
  }

  AlertQuery _query(int page) => AlertQuery(
    from: _clock().toUtc().subtract(window).toIso8601String(),
    page: page,
    size: pageSize,
  );

  void _updatePolling() {
    _poll?.cancel();
    if (_active && _foreground) {
      _poll = Timer.periodic(pollInterval, (_) {
        if (!offline.value && _inFlight == null) {
          unawaited(_load(poll: true));
        }
      });
    }
  }

  /// Reads the alert type catalogue once; the vehicle's alerts screen shares these names.
  Future<void> loadTypeNames() async {
    if (typeNames.isNotEmpty) {
      return;
    }
    try {
      final page = await _repository.listAlertTypes(size: 100);
      typeNames.assignAll({
        for (final type in page.items)
          if (type.name != null) type.code: type.name!,
      });
    } on AppFailure {
      // The codes stay; the screen still shows every alert.
    }
  }

  void _restoreCache() {
    final scope = _scope;
    if (scope == null) {
      return;
    }
    final read = _cache.read('alerts.read:$scope');
    if (read != null) {
      readIds.assignAll(
        (read.data['ids'] as List? ?? const []).whereType<String>(),
      );
      final before = read.data['before'];
      readBefore.value = before is String ? DateTime.tryParse(before) : null;
    }
    final cached = _cache.read('alerts:$scope');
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
    final scope = _scope;
    if (scope == null) {
      return;
    }
    await _cache.write('alerts:$scope', {
      'items': [
        for (final alert in items.take(pageSize)) occurrenceToJson(alert),
      ],
    }, at);
  }

  Future<void> _saveReadState() async {
    final scope = _scope;
    if (scope == null) {
      return;
    }
    // Only ids still in the window are worth keeping.
    final shown = {for (final alert in items) alert.id};
    await _cache.write('alerts.read:$scope', {
      'ids': readIds.where(shown.contains).toList(),
      'before': readBefore.value?.toIso8601String(),
    }, _clock().toUtc());
  }

  /// The fields [AlertOccurrenceDto.fromJson] reads back.
  static Map<String, dynamic> occurrenceToJson(AlertOccurrence alert) => {
    'id': alert.id,
    'alertCode': alert.code,
    'status': alert.statusRaw,
    'severity': alert.severity,
    'vehicleId': alert.vehicleId,
    'driverId': alert.driverId,
    'companyId': alert.companyId,
    'detectedAt': alert.detectedAt?.toIso8601String(),
    'lastDetectedAt': alert.lastDetectedAt?.toIso8601String(),
    'occurrenceCount': alert.occurrenceCount,
    'incidentId': alert.incidentId,
    'latitude': alert.latitude,
    'longitude': alert.longitude,
    'speed': alert.speedKmh,
    'measuredValue': alert.measuredValue,
    'acknowledgedAt': alert.acknowledgedAt?.toIso8601String(),
    'resolution': alert.resolution,
  };
}
