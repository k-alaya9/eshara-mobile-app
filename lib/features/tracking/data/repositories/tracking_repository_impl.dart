import 'dart:async';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/realtime/realtime_client.dart';
import '../../../../core/realtime/realtime_frame.dart';
import '../../domain/entities/vehicle_location.dart';
import '../../domain/repositories/tracking_repository.dart';
import '../datasources/tracking_remote_data_source.dart';

class TrackingRepositoryImpl implements TrackingRepository {
  TrackingRepositoryImpl({
    required this.remote,
    required this.realtime,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final TrackingRemoteDataSource remote;
  final RealtimeClient realtime;
  final DateTime Function() _clock;

  /// How many live subscriptions are open per vehicle. A vehicle leaves the realtime subscription only when its
  /// last listener goes away, so two screens can watch the same vehicle safely.
  final Map<String, int> _listeners = {};

  @override
  Future<VehicleLocation?> latestLocation(String vehicleId) async {
    final now = _clock();
    try {
      final dto = await remote.latestLocation(vehicleId);
      return dto.toLocation(vehicleId, receivedAt: now);
    } on AppFailure catch (failure) {
      // A vehicle that never reported has no position: that is an answer, not an error.
      if (failure.kind == FailureKind.notFound) {
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<void> watchVehicles(Iterable<String> vehicleIds) async {
    final ids = vehicleIds.toSet();
    if (ids.isEmpty) {
      return;
    }
    await realtime.start();
    realtime.subscribe(ids);
  }

  @override
  void unwatchVehicles(Iterable<String> vehicleIds) {
    final ids = vehicleIds.where((id) => !_listeners.containsKey(id)).toSet();
    realtime.unsubscribe(ids);
  }

  @override
  Stream<VehicleLocation> liveLocations(String vehicleId) {
    late StreamSubscription<VehicleLocationFrame> subscription;
    late StreamController<VehicleLocation> controller;
    controller = StreamController<VehicleLocation>(
      onListen: () {
        _listeners[vehicleId] = (_listeners[vehicleId] ?? 0) + 1;
        // A failure to start the link surfaces on this stream instead of disappearing into an unawaited future.
        watchVehicles([vehicleId])
            .catchError((Object error) => controller.addError(error));
        subscription = realtime.positions
            .where((frame) => frame.vehicleId == vehicleId)
            .listen((frame) => controller.add(_toLocation(frame)));
      },
      onCancel: () async {
        await subscription.cancel();
        final remaining = (_listeners[vehicleId] ?? 1) - 1;
        if (remaining <= 0) {
          _listeners.remove(vehicleId);
          unwatchVehicles([vehicleId]);
        } else {
          _listeners[vehicleId] = remaining;
        }
      },
    );
    return controller.stream;
  }

  @override
  Stream<RealtimeState> get connectionStates => realtime.states;

  @override
  RealtimeState get connectionState => realtime.state;

  @override
  Future<void> stopRealtime() async {
    _listeners.clear();
    await realtime.stop();
  }

  VehicleLocation _toLocation(VehicleLocationFrame frame) {
    return VehicleLocation(
      vehicleId: frame.vehicleId,
      latitude: frame.latitude,
      longitude: frame.longitude,
      speedKmh: frame.speedKmh,
      headingDegrees: frame.heading,
      ignition: frame.ignition,
      statusRaw: frame.status,
      receivedAt: _clock(),
      recordedAt: frame.recordedAt,
      source: LocationSource.live,
    );
  }
}
