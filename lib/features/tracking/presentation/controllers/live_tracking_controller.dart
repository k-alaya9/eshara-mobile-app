import 'dart:async';

import 'package:get/get.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/realtime/realtime_client.dart';
import '../../domain/entities/vehicle_location.dart';
import '../../domain/repositories/tracking_repository.dart';

/// The live-positions contract for the map and the vehicle list.
///
/// - [positions] holds the newest known position per vehicle. Each entry says whether it is live or last known
///   through [isLive]; the UI must not show a last-known position as live.
/// - [connection] mirrors the realtime link. While it is not `live`, positions are shown with their timestamp.
/// - Staleness is re-evaluated on a timer, so a vehicle that stops reporting turns from live to last known without
///   a new message.
class LiveTrackingController extends GetxController {
  LiveTrackingController({
    TrackingRepository? repository,
    DateTime Function()? clock,
    Duration? liveWindow,
    Duration tick = const Duration(seconds: 15),
  }) : _injectedRepository = repository,
       _clock = clock ?? DateTime.now,
       _liveWindow = liveWindow ?? AppConfig.liveWindow,
       _tickInterval = tick;

  final TrackingRepository? _injectedRepository;
  final DateTime Function() _clock;
  final Duration _liveWindow;
  final Duration _tickInterval;

  TrackingRepository get _repository =>
      _injectedRepository ?? Get.find<TrackingRepository>();

  final positions = <String, VehicleLocation>{}.obs;
  final connection = RealtimeState.idle.obs;

  /// When the newest live update arrived, in UTC.
  final lastUpdatedAt = Rxn<DateTime>();

  /// Incremented on every tick, so widgets that read [isLive] rebuild when a position goes stale.
  final clockTick = 0.obs;

  final failure = Rxn<AppFailure>();

  final Map<String, StreamSubscription<VehicleLocation>> _subscriptions = {};
  StreamSubscription<RealtimeState>? _connectionSubscription;
  Timer? _ticker;

  Set<String> get watchedVehicleIds => Set.unmodifiable(_subscriptions.keys);

  @override
  void onInit() {
    super.onInit();
    connection.value = _repository.connectionState;
    _connectionSubscription = _repository.connectionStates.listen(
      (state) => connection.value = state,
    );
    _ticker = Timer.periodic(_tickInterval, (_) => clockTick.value++);
  }

  /// Starts the link if needed and listens to [vehicleIds]. A vehicle already watched is not subscribed twice.
  Future<void> watchVehicles(Iterable<String> vehicleIds) async {
    final fresh = vehicleIds
        .where((id) => !_subscriptions.containsKey(id))
        .toSet();
    if (fresh.isEmpty) {
      return;
    }
    try {
      for (final id in fresh) {
        _subscriptions[id] = _repository
            .liveLocations(id)
            .listen(_onLive, onError: _onError);
      }
      await _repository.watchVehicles(fresh);
    } on AppFailure catch (error) {
      failure.value = error;
    }
  }

  /// Stops listening to [vehicleIds]. Their last positions stay in [positions], marked as last known.
  Future<void> unwatchVehicles(Iterable<String> vehicleIds) async {
    for (final id in vehicleIds.toList()) {
      await _subscriptions.remove(id)?.cancel();
    }
  }

  /// Fetches the latest position over REST and keeps it if it is newer than the one held. It is a snapshot, not live.
  Future<void> loadSnapshot(String vehicleId) async {
    try {
      final latest = await _repository.latestLocation(vehicleId);
      if (latest == null) {
        return;
      }
      final held = positions[vehicleId];
      if (held == null || latest.lastUpdatedAt.isAfter(held.lastUpdatedAt)) {
        positions[vehicleId] = latest;
      }
    } on AppFailure catch (error) {
      failure.value = error;
    }
  }

  /// True only for a realtime position within the live window of the current time.
  bool isLive(String vehicleId) {
    final position = positions[vehicleId];
    return position != null && position.isLiveAt(_clock(), _liveWindow);
  }

  void _onLive(VehicleLocation position) {
    positions[position.vehicleId] = position;
    lastUpdatedAt.value = position.receivedAt;
  }

  void _onError(Object error) {
    if (error is AppFailure) {
      failure.value = error;
    }
  }

  @override
  void onClose() {
    _ticker?.cancel();
    unawaited(_connectionSubscription?.cancel());
    for (final subscription in _subscriptions.values) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
    super.onClose();
  }
}
