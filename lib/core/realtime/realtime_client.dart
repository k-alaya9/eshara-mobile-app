import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:math';

import '../config/app_config.dart';
import '../network/token_refresher.dart';
import 'realtime_frame.dart';
import 'realtime_transport.dart';

/// Connection state of the realtime link.
enum RealtimeState {
  /// Not started, or stopped by the app (logout, session end).
  idle,

  /// The first connection attempt is in progress.
  connecting,

  /// The server has said `connected`. Positions received now are live.
  live,

  /// The link dropped and the client is retrying. Positions shown now are last known, not live.
  reconnecting,

  /// Stopped after repeated failures, or because there is no session. Call `start()` again to retry.
  offline,
}

/// Where and how to open the socket. The token travels in [headers] (`Authorization: Bearer …`), never in [uri].
class RealtimeHandshake {
  const RealtimeHandshake({required this.uri, this.headers = const {}});

  final Uri uri;
  final Map<String, String> headers;
}

/// The app's one realtime connection (REALTIME_CONTRACT).
///
/// - One socket for the whole app: `start()` is idempotent.
/// - After every (re)connection it waits for `connected`, then sends `subscribe` (every vehicle the user may see) and,
///   when the dashboard feed is wanted, `subscribe-dashboard`. The server keeps no subscription between connections.
/// - A `ping` is sent every [AppConfig.realtimeHeartbeat]; a link silent for [AppConfig.realtimeSilenceLimit] is
///   treated as dead and reconnected.
/// - Close 1008 (authentication no longer valid) and a refused handshake refresh the token before reconnecting; a
///   denied refresh stops the client. Close 4500, 1011, 1006 and silence reconnect with back-off (1 s doubling to
///   30 s, +20 % jitter).
/// - Positions are de-duplicated by `eventId`, and an older fix than the last one seen for a vehicle is dropped.
///   Only vehicles the caller subscribed to are delivered.
class RealtimeClient {
  RealtimeClient({
    required this.resolveHandshake,
    required this.transportFactory,
    required TokenRefresher tokenRefresher,
    Duration Function(int attempt)? backoff,
    DateTime Function()? clock,
    Random? random,
  }) : _refresher = tokenRefresher,
       _backoff = backoff ?? _defaultBackoff(random ?? Random()),
       _clock = clock ?? DateTime.now;

  /// Close code: the token expired, the user logged out anywhere, or both permissions were withdrawn.
  static const closeAuthenticationInvalid = 1008;

  /// Close code: the client read too slowly (`SESSION_NOT_RELIABLE`).
  static const closeSlowConsumer = 4500;

  static const _seenEventLimit = 2000;

  final Future<RealtimeHandshake?> Function() resolveHandshake;
  final RealtimeTransport Function() transportFactory;
  final TokenRefresher _refresher;
  final Duration Function(int attempt) _backoff;
  final DateTime Function() _clock;

  final StreamController<RealtimeState> _states =
      StreamController<RealtimeState>.broadcast();
  final StreamController<VehicleLocationFrame> _positions =
      StreamController<VehicleLocationFrame>.broadcast();
  final StreamController<DashboardSummaryFrame> _dashboard =
      StreamController<DashboardSummaryFrame>.broadcast();
  final StreamController<ErrorFrame> _errors =
      StreamController<ErrorFrame>.broadcast();

  RealtimeState _state = RealtimeState.idle;
  bool _started = false;
  int _failures = 0;
  final Set<String> _subscribed = {};
  String? _dashboardPeriod;
  final LinkedHashSet<String> _seenEvents = LinkedHashSet<String>();
  final Map<String, DateTime> _latestFix = {};
  RealtimeTransport? _transport;
  StreamSubscription<String>? _frames;
  Timer? _retryTimer;
  Timer? _heartbeat;
  DateTime? _lastInbound;

  RealtimeState get state => _state;
  Stream<RealtimeState> get states => _states.stream;

  /// Positions of the subscribed vehicles only.
  Stream<VehicleLocationFrame> get positions => _positions.stream;

  /// Dashboard summaries, while [subscribeDashboard] is active.
  Stream<DashboardSummaryFrame> get dashboardSummaries => _dashboard.stream;

  /// Messages the server refused (`INVALID_SUBSCRIPTION`, `FORBIDDEN`, …). The connection stays open.
  Stream<ErrorFrame> get errors => _errors.stream;

  Set<String> get subscribedVehicleIds => Set.unmodifiable(_subscribed);

  /// Opens the connection. Does nothing when already started.
  Future<void> start() async {
    if (_started) {
      return;
    }
    _started = true;
    _failures = 0;
    await _open();
  }

  /// Closes the connection and stops reconnecting. Used on logout and when the session ends.
  Future<void> stop() async {
    _started = false;
    _retryTimer?.cancel();
    _heartbeat?.cancel();
    await _frames?.cancel();
    _frames = null;
    final transport = _transport;
    _transport = null;
    await transport?.close();
    _subscribed.clear();
    _dashboardPeriod = null;
    _seenEvents.clear();
    _latestFix.clear();
    _setState(RealtimeState.idle);
  }

  /// Adds vehicles to the local subscription. Duplicate ids are ignored.
  void subscribe(Iterable<String> vehicleIds) => _subscribed.addAll(vehicleIds);

  void unsubscribe(Iterable<String> vehicleIds) =>
      _subscribed.removeAll(vehicleIds);

  /// Starts the dashboard feed for `today`, `7d` or `30d`. Kept across reconnects.
  void subscribeDashboard({String period = 'today'}) {
    _dashboardPeriod = period;
    if (_state == RealtimeState.live) {
      _transport?.send(
        jsonEncode({'type': 'subscribe-dashboard', 'period': period}),
      );
    }
  }

  void unsubscribeDashboard() {
    final wasSubscribed = _dashboardPeriod != null;
    _dashboardPeriod = null;
    if (wasSubscribed && _state == RealtimeState.live) {
      _transport?.send(jsonEncode({'type': 'unsubscribe-dashboard'}));
    }
  }

  Future<void> dispose() async {
    await stop();
    await _positions.close();
    await _dashboard.close();
    await _errors.close();
    await _states.close();
  }

  Future<void> _open() async {
    if (!_started) {
      return;
    }
    _setState(
      _failures == 0 ? RealtimeState.connecting : RealtimeState.reconnecting,
    );
    final handshake = await resolveHandshake();
    if (handshake == null) {
      // No session: there is nothing to connect with.
      await stop();
      return;
    }
    final transport = transportFactory();
    try {
      await transport.connect(handshake.uri, headers: handshake.headers);
    } on Object {
      unawaited(transport.close().catchError((_) {}));
      // The handshake's HTTP status is not visible here: a refused token looks like any other failed upgrade.
      await _onFailure(refreshFirst: true);
      return;
    }
    _transport = transport;
    _lastInbound = _clock();
    _frames = transport.frames.listen(
      _onFrame,
      onDone: () => _onSocketClosed(transport),
      onError: (Object _, StackTrace _) => _onSocketClosed(transport),
      cancelOnError: true,
    );
    _heartbeat?.cancel();
    _heartbeat = Timer.periodic(
      AppConfig.realtimeHeartbeat,
      (_) => _beat(transport),
    );
  }

  void _onFrame(String raw) {
    _lastInbound = _clock();
    final frame = RealtimeFrame.parse(raw);
    switch (frame) {
      case ConnectedFrame():
        _failures = 0;
        _setState(RealtimeState.live);
        _sendSubscriptions();
      case VehicleLocationFrame():
        if (_subscribed.contains(frame.vehicleId) && _isNew(frame)) {
          _positions.add(frame);
        }
      case DashboardSummaryFrame():
        if (_dashboardPeriod != null && !_dashboard.isClosed) {
          _dashboard.add(frame);
        }
      case ErrorFrame():
        if (!_errors.isClosed) {
          _errors.add(frame);
        }
      case SubscribedFrame() ||
          UnsubscribedFrame() ||
          DashboardSubscribedFrame() ||
          DashboardUnsubscribedFrame() ||
          PongFrame() ||
          UnknownFrame() ||
          null:
        break;
    }
  }

  void _sendSubscriptions() {
    final transport = _transport;
    if (transport == null) {
      return;
    }
    transport.send(jsonEncode({'type': 'subscribe'}));
    final period = _dashboardPeriod;
    if (period != null) {
      transport.send(
        jsonEncode({'type': 'subscribe-dashboard', 'period': period}),
      );
    }
  }

  /// False for a redelivered event or a fix older than the newest one seen for its vehicle.
  bool _isNew(VehicleLocationFrame frame) {
    final eventId = frame.eventId;
    if (eventId != null) {
      if (!_seenEvents.add(eventId)) {
        return false;
      }
      if (_seenEvents.length > _seenEventLimit) {
        _seenEvents.remove(_seenEvents.first);
      }
    }
    final at = frame.recordedAt;
    if (at == null) {
      return true;
    }
    final latest = _latestFix[frame.vehicleId];
    if (latest != null && at.isBefore(latest)) {
      return false;
    }
    _latestFix[frame.vehicleId] = at;
    return true;
  }

  void _beat(RealtimeTransport transport) {
    if (_transport != transport) {
      return;
    }
    final silent = _clock().difference(_lastInbound ?? _clock());
    if (silent > AppConfig.realtimeSilenceLimit) {
      _onSocketClosed(transport);
      return;
    }
    transport.send(jsonEncode({'type': 'ping'}));
  }

  void _onSocketClosed(RealtimeTransport transport) {
    // A stale callback from a socket that was already replaced must not schedule another reconnect.
    if (_transport != transport) {
      return;
    }
    final code = transport.closeCode;
    _transport = null;
    _heartbeat?.cancel();
    _frames?.cancel();
    _frames = null;
    unawaited(transport.close().catchError((_) {}));
    unawaited(_onFailure(refreshFirst: code == closeAuthenticationInvalid));
  }

  Future<void> _onFailure({required bool refreshFirst}) async {
    if (!_started) {
      return;
    }
    _failures++;
    if (_failures > AppConfig.realtimeMaxFailures) {
      _started = false;
      _setState(RealtimeState.offline);
      return;
    }
    _setState(RealtimeState.reconnecting);
    if (refreshFirst) {
      final outcome = await _refresher.refresh();
      if (outcome == RefreshOutcome.denied) {
        _started = false;
        _setState(RealtimeState.offline);
        return;
      }
    }
    if (!_started) {
      return;
    }
    _retryTimer?.cancel();
    _retryTimer = Timer(_backoff(_failures - 1), () => unawaited(_open()));
  }

  void _setState(RealtimeState next) {
    if (next == _state) {
      return;
    }
    _state = next;
    if (!_states.isClosed) {
      _states.add(next);
    }
  }

  static Duration Function(int attempt) _defaultBackoff(Random random) {
    return (attempt) {
      final base = min(30000, 1000 * pow(2, attempt).toInt());
      final jitter = base * 0.2 * random.nextDouble();
      return Duration(milliseconds: (base + jitter).round());
    };
  }
}
