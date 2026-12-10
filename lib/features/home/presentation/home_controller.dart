import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../core/cache/cache_store.dart';
import '../../../core/config/app_config.dart';
import '../../../core/connectivity/connectivity_service.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/state/view_status.dart';
import '../../../core/storage/app_preferences.dart';
import '../../auth/domain/entities/auth_session.dart';
import '../../auth/presentation/controllers/auth_controller.dart';
import '../data/home_repository.dart';
import '../domain/home_snapshot.dart';

/// The cache key of a user's home: one per user and company (M07 rule 2).
String homeCacheKey(AuthSession session) =>
    'home:${session.user.id}:${session.user.companyId ?? '-'}';

/// State of the home screen (M07).
///
/// - Cached data is shown at once, then refreshed (rule 1). Data older than 24 h is flagged as old (rule 3).
/// - While the screen is open and the app is in the foreground, counts, the incident strip and alerts are refreshed
///   every [AppConfig.homePollInterval] (≤ 10 s). The backend pushes no alert or incident events
///   (REALTIME_CONTRACT §8), so this is polling. In the background it stops; on return it refreshes.
/// - No network: the cached data stays with the offline strip. A failed refresh with a network keeps the cached data
///   and reports [failure] once (the page shows it as a toast).
class HomeController extends GetxController with WidgetsBindingObserver {
  HomeController({
    HomeRepository? repository,
    AuthController? auth,
    CacheStore? cache,
    ConnectivityService? connectivity,
    AppPreferences? preferences,
    DateTime Function()? clock,
    Duration? pollInterval,
  }) : _injectedRepository = repository,
       _injectedAuth = auth,
       _injectedCache = cache,
       _injectedConnectivity = connectivity,
       _injectedPreferences = preferences,
       _clock = clock ?? DateTime.now,
       _pollInterval = pollInterval ?? AppConfig.homePollInterval;

  final HomeRepository? _injectedRepository;
  final AuthController? _injectedAuth;
  final CacheStore? _injectedCache;
  final ConnectivityService? _injectedConnectivity;
  final AppPreferences? _injectedPreferences;
  final DateTime Function() _clock;
  final Duration _pollInterval;

  HomeRepository get _repository =>
      _injectedRepository ?? Get.find<HomeRepository>();
  AuthController get _auth => _injectedAuth ?? Get.find<AuthController>();
  CacheStore get _cache => _injectedCache ?? Get.find<CacheStore>();
  ConnectivityService get _connectivity =>
      _injectedConnectivity ?? Get.find<ConnectivityService>();
  AppPreferences get _preferences =>
      _injectedPreferences ?? Get.find<AppPreferences>();

  final snapshot = Rxn<HomeSnapshot>();
  final status = ViewStatus.idle.obs;
  final failure = Rxn<AppFailure>();

  /// When the shown data was last loaded from the server.
  final lastSync = Rxn<DateTime>();

  /// The last refresh could not reach the server, or the device has no network.
  final offline = false.obs;

  Timer? _poll;
  bool _inFlight = false;
  bool _pendingFull = false;
  bool _foreground = true;
  int _generation = 0;
  Worker? _onlineWorker;

  bool get isStale {
    final at = lastSync.value;
    return at != null && _clock().difference(at) > AppConfig.cacheStaleAfter;
  }

  String? get _cacheKey {
    final session = _auth.current;
    return session == null ? _preferences.lastHomeKey : homeCacheKey(session);
  }

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _restoreCache();
    offline.value = !_connectivity.online.value;
    _onlineWorker = ever<bool>(_connectivity.online, (online) {
      offline.value = !online;
      if (online) {
        unawaited(refreshHome());
      }
    });
    unawaited(refreshHome());
    _startPolling();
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
    final foreground = state == AppLifecycleState.resumed;
    if (foreground == _foreground) {
      return;
    }
    _foreground = foreground;
    if (foreground) {
      unawaited(refreshHome());
      _startPolling();
    } else {
      _poll?.cancel();
    }
  }

  /// Reloads every section. Pull to refresh calls this.
  Future<void> refreshHome() => _load(full: true);

  void _startPolling() {
    _poll?.cancel();
    _poll = Timer.periodic(_pollInterval, (_) {
      if (_foreground && !offline.value) {
        unawaited(_load(full: false));
      }
    });
  }

  void _restoreCache() {
    final key = _cacheKey;
    final entry = key == null ? null : _cache.read(key);
    if (entry == null) {
      return;
    }
    try {
      snapshot.value = HomeSnapshot.fromJson(entry.data);
      lastSync.value = entry.savedAt;
      status.value = ViewStatus.success;
    } on Object {
      // A cache written by an older version: ignore it and load fresh data.
    }
  }

  Future<void> _load({required bool full}) async {
    if (_inFlight) {
      // A poll is running: a pull to refresh still gets its full reload right after it.
      _pendingFull = _pendingFull || full;
      return;
    }
    final session = _auth.current;
    if (session == null) {
      // Opened from the splash without a session (offline start): try to restore it first.
      if (!offline.value) {
        await _auth.restoreSession();
      }
      if (_auth.current == null) {
        offline.value = true;
        return;
      }
    }
    _inFlight = true;
    final generation = ++_generation;
    final previous = snapshot.value;
    status.value = previous == null
        ? ViewStatus.loading
        : ViewStatus.refreshing;
    try {
      final next = await _repository.load(
        session: _auth.current!,
        previous: previous,
        full: full || previous == null,
      );
      if (generation != _generation) {
        return;
      }
      final now = _clock();
      snapshot.value = next;
      lastSync.value = now;
      offline.value = false;
      failure.value = null;
      status.value = ViewStatus.success;
      final key = homeCacheKey(_auth.current!);
      await _cache.write(key, next.toJson(), now);
      await _preferences.setLastHomeKey(key);
    } on AppFailure catch (error) {
      if (generation != _generation) {
        return;
      }
      final network =
          error.kind == FailureKind.network ||
          error.kind == FailureKind.timeout;
      offline.value = network;
      // A failed poll is not worth a toast; a failed full refresh is.
      if (full || previous == null) {
        failure.value = error;
      }
      status.value = snapshot.value == null
          ? ViewStatus.error
          : ViewStatus.success;
    } finally {
      _inFlight = false;
      if (_pendingFull) {
        _pendingFull = false;
        unawaited(_load(full: true));
      }
    }
  }
}
