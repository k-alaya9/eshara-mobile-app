import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../../core/cache/cache_store.dart';
import '../../../../core/connectivity/connectivity_service.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/realtime/realtime_client.dart';
import '../../../../core/realtime/realtime_frame.dart';
import '../../../../core/state/view_status.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/fleet_vehicle.dart';
import '../../domain/entities/vehicle.dart';
import '../../domain/entities/vehicle_filter.dart';
import '../../domain/repositories/vehicle_repository.dart';

/// The company's vehicles for the map (M08) and the list (M09), with live positions.
///
/// - Loads every vehicle the user may see (pages of 100, up to [maxVehicles]); the server already limits the list to
///   the user's scope and company (contract §5).
/// - Subscribes them on the realtime link; each `vehicle.location.updated` updates its vehicle in place. A late fix
///   never moves a vehicle backwards.
/// - Caches the fleet per user and company, and shows it at once on the next open or without a network, with its
///   time. A cached or REST position is never marked live.
/// - In the background the live feed stops; back in the foreground the fleet is read again (M08).
class FleetController extends GetxController with WidgetsBindingObserver {
  FleetController({
    VehicleRepository? repository,
    RealtimeClient? realtime,
    AuthController? auth,
    CacheStore? cache,
    ConnectivityService? connectivity,
    DateTime Function()? clock,
  }) : _injectedRepository = repository,
       _injectedRealtime = realtime,
       _injectedAuth = auth,
       _injectedCache = cache,
       _injectedConnectivity = connectivity,
       _clock = clock ?? DateTime.now;

  static const pageSize = 100;
  static const maxVehicles = 1000;

  final VehicleRepository? _injectedRepository;
  final RealtimeClient? _injectedRealtime;
  final AuthController? _injectedAuth;
  final CacheStore? _injectedCache;
  final ConnectivityService? _injectedConnectivity;
  final DateTime Function() _clock;

  VehicleRepository get _repository =>
      _injectedRepository ?? Get.find<VehicleRepository>();
  AuthController get _auth => _injectedAuth ?? Get.find<AuthController>();
  CacheStore get _cache => _injectedCache ?? Get.find<CacheStore>();
  ConnectivityService get _connectivity =>
      _injectedConnectivity ?? Get.find<ConnectivityService>();

  /// The realtime link, when it can be built (no API configured in tests or a broken build: no live feed).
  RealtimeClient? get _realtime {
    final injected = _injectedRealtime;
    if (injected != null) {
      return injected;
    }
    if (!Get.isRegistered<RealtimeClient>()) {
      return null;
    }
    try {
      return Get.find<RealtimeClient>();
    } on AppFailure {
      return null;
    }
  }

  final vehicles = <String, FleetVehicle>{}.obs;
  final status = ViewStatus.idle.obs;
  final failure = Rxn<AppFailure>();
  final lastSync = Rxn<DateTime>();
  final offline = false.obs;

  /// The company has more vehicles than the app loads; the list says so.
  final truncated = false.obs;
  final connection = RealtimeState.idle.obs;

  /// The current time, every second, for «قبل X ث» and for vehicles turning offline after 10 minutes.
  final now = DateTime.now().toUtc().obs;

  /// The vehicle the map keeps centred, until the user moves the map.
  final followedId = RxnString();

  /// The vehicle selected on the map (its card is open).
  final selectedId = RxnString();

  Timer? _ticker;
  StreamSubscription<VehicleLocationFrame>? _frames;
  StreamSubscription<RealtimeState>? _states;
  Worker? _onlineWorker;
  Future<void>? _inFlight;
  bool _foreground = true;

  String? get _cacheKey {
    final user = _auth.current?.user;
    return user == null ? null : 'fleet:${user.id}:${user.companyId ?? '-'}';
  }

  FleetVehicle? vehicle(String id) => vehicles[id];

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
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      now.value = _clock().toUtc();
    });
    unawaited(load());
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _onlineWorker?.dispose();
    unawaited(_stopLive());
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
      unawaited(load());
    } else {
      unawaited(_stopLive());
    }
  }

  /// Reads the whole fleet again (pull to refresh, back online, back in the foreground). A call while a load is
  /// running waits for that load instead of starting another.
  Future<void> load() =>
      _inFlight ??= _load().whenComplete(() => _inFlight = null);

  Future<void> _load() async {
    status.value = vehicles.isEmpty
        ? ViewStatus.loading
        : ViewStatus.refreshing;
    try {
      final loaded = <Vehicle>[];
      var page = 0;
      var total = 0;
      while (true) {
        final result = await _repository.searchVehicles(
          VehicleQuery(size: pageSize, page: page),
        );
        loaded.addAll(result.items);
        total = result.totalElements;
        if (!result.hasNext || loaded.length >= maxVehicles) {
          break;
        }
        page++;
      }
      final next = <String, FleetVehicle>{};
      for (final vehicle in loaded.take(maxVehicles)) {
        final fresh = FleetVehicle.fromVehicle(vehicle);
        final held = vehicles[vehicle.id];
        // A live fix newer than the record's stays.
        next[vehicle.id] = held != null && held.live && _isNewer(held, fresh)
            ? held
            : fresh;
      }
      vehicles.assignAll(next);
      truncated.value = total > next.length;
      final at = _clock().toUtc();
      lastSync.value = at;
      now.value = at;
      offline.value = false;
      failure.value = null;
      status.value = next.isEmpty ? ViewStatus.empty : ViewStatus.success;
      await _saveCache(at);
      await _startLive();
    } on AppFailure catch (error) {
      failure.value = error;
      offline.value =
          error.kind == FailureKind.network ||
          error.kind == FailureKind.timeout;
      status.value = vehicles.isEmpty ? ViewStatus.error : ViewStatus.success;
    }
  }

  /// Every vehicle that passes [filter] and the search, the most urgent first: stolen, then alert, then the newest fix
  /// (M09).
  List<FleetVehicle> sorted({
    VehicleFilter filter = VehicleFilter.none,
    String query = '',
  }) {
    final at = now.value;
    final list = vehicles.values.where((vehicle) {
      return filter.matches(vehicle, at) && vehicle.matches(query);
    }).toList();
    int rank(FleetVehicle v) => switch (v.statusAt(at)) {
      VehicleLiveStatus.stolen => 0,
      VehicleLiveStatus.alert => 1,
      _ => 2,
    };
    list.sort((a, b) {
      final byRank = rank(a).compareTo(rank(b));
      if (byRank != 0) {
        return byRank;
      }
      final aAt = a.lastFixAt;
      final bAt = b.lastFixAt;
      if (aAt == null || bAt == null) {
        return aAt == null ? (bAt == null ? 0 : 1) : -1;
      }
      return bAt.compareTo(aAt);
    });
    return list;
  }

  /// How many vehicles are in each state, over the whole fleet (not the search result, M09 rule 1). With [within],
  /// only the vehicles of its group and branch are counted, so the quick chips agree with the filters sheet.
  Map<VehicleLiveStatus, int> counts({VehicleFilter? within}) {
    final at = now.value;
    final result = <VehicleLiveStatus, int>{};
    for (final vehicle in vehicles.values) {
      if (within != null && !within.matchesScope(vehicle)) {
        continue;
      }
      final state = vehicle.statusAt(at);
      result[state] = (result[state] ?? 0) + 1;
    }
    return result;
  }

  /// The group names in the fleet, sorted (S02).
  List<String> get groupNames => _names((vehicle) => vehicle.groupName);

  /// The branch (fleet) names in the fleet, sorted (S02).
  List<String> get branchNames => _names((vehicle) => vehicle.fleetName);

  List<String> _names(String? Function(FleetVehicle) pick) {
    final names = <String>{
      for (final vehicle in vehicles.values)
        if (pick(vehicle) case final name? when name.trim().isNotEmpty) name,
    };
    return names.toList()..sort();
  }

  void select(String? id) => selectedId.value = id;

  /// Keeps [id] centred on the map, and selects it.
  void follow(String id) {
    selectedId.value = id;
    followedId.value = id;
  }

  void stopFollowing() => followedId.value = null;

  Future<void> _startLive() async {
    final realtime = _realtime;
    if (realtime == null || !_foreground) {
      return;
    }
    realtime.subscribe(vehicles.keys);
    _frames ??= realtime.positions.listen(_onFrame);
    _states ??= realtime.states.listen((state) => connection.value = state);
    connection.value = realtime.state;
    try {
      await realtime.start();
    } on AppFailure catch (error) {
      failure.value = error;
    }
  }

  Future<void> _stopLive() async {
    await _frames?.cancel();
    _frames = null;
    await _states?.cancel();
    _states = null;
    final realtime = _realtime;
    if (realtime != null) {
      // The link is the app's; the vehicle details screen subscribes its own vehicle again when it needs it.
      realtime.unsubscribe(vehicles.keys);
    }
  }

  void _onFrame(VehicleLocationFrame frame) {
    final held = vehicles[frame.vehicleId];
    if (held == null) {
      return;
    }
    final next = held.withFrame(frame);
    if (!identical(next, held)) {
      vehicles[frame.vehicleId] = next;
    }
  }

  static bool _isNewer(FleetVehicle a, FleetVehicle b) {
    final aAt = a.lastFixAt;
    final bAt = b.lastFixAt;
    return aAt != null && (bAt == null || aAt.isAfter(bAt));
  }

  void _restoreCache() {
    final key = _cacheKey;
    final entry = key == null ? null : _cache.read(key);
    if (entry == null) {
      return;
    }
    try {
      final list = entry.data['vehicles'] as List;
      vehicles.assignAll({
        for (final item in list)
          if (item is Map<String, dynamic>)
            item['id'] as String: FleetVehicle.fromJson(item),
      });
      lastSync.value = entry.savedAt;
      status.value = vehicles.isEmpty ? ViewStatus.empty : ViewStatus.success;
    } on Object {
      // A cache from an older version: load fresh data instead.
    }
  }

  Future<void> _saveCache(DateTime at) async {
    final key = _cacheKey;
    if (key == null) {
      return;
    }
    await _cache.write(key, {
      'vehicles': [for (final vehicle in vehicles.values) vehicle.toJson()],
    }, at);
  }
}
