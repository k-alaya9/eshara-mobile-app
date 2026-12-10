import 'dart:async';

import 'package:get/get.dart';

import '../../../../core/cache/cache_store.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/state/view_status.dart';
import '../../domain/entities/trip.dart';
import '../../domain/repositories/trip_repository.dart';

/// A stretch of the track drawn in one style.
enum SegmentKind {
  /// Below 20 km/h.
  slow,

  /// Normal driving.
  normal,

  /// Above the speed limit.
  fast,

  /// No signal for more than 10 minutes (M13 rule 2): a grey dashed line.
  gap,
}

class RouteSegment {
  const RouteSegment(this.kind, this.points);

  final SegmentKind kind;
  final List<RoutePoint> points;
}

/// One trip's route and its playback (M13).
///
/// - Points come from `GET /trip-service/trips/{tripId}/playback` (at most [maxPoints]); the timeline gives the stops
///   (≥ 2 min) and the driving events.
/// - Playback: at ×1 one second plays one minute of the trip; ×1 → ×2 → ×4 → ×8 (×4 by default). Dragging the bar
///   jumps to that moment.
/// - The last [cachedRoutes] routes opened are kept for offline use (M13 rule 3).
class TripRouteController extends GetxController {
  TripRouteController({
    TripRepository? repository,
    CacheStore? cache,
    this.initialTrip,
    this.tick = const Duration(milliseconds: 100),
  }) : _injectedRepository = repository,
       _injectedCache = cache;

  /// The trip to show; when null it comes from the route argument.
  final Trip? initialTrip;

  static const maxPoints = 3000;
  static const cachedRoutes = 5;
  static const speeds = [1, 2, 4, 8];
  static const gapLimit = Duration(minutes: 10);
  static const minStop = Duration(minutes: 2);

  /// Without a limit from the server, above this is drawn as speeding.
  static const defaultSpeedLimitKmh = 100.0;

  /// Trip seconds played per real second at ×1.
  static const secondsPerSecond = 60;

  final Duration tick;
  final TripRepository? _injectedRepository;
  final CacheStore? _injectedCache;
  late Trip? _trip = initialTrip;

  TripRepository get _repository =>
      _injectedRepository ?? Get.find<TripRepository>();
  CacheStore get _cache => _injectedCache ?? Get.find<CacheStore>();

  final status = ViewStatus.idle.obs;
  final failure = Rxn<AppFailure>();
  final playback = Rxn<TripPlayback>();

  /// Where the cursor is, 0 (start) to 1 (end).
  final progress = 0.0.obs;
  final playing = false.obs;
  final speed = 4.obs;

  Timer? _timer;

  Trip? get trip => _trip;

  @override
  void onInit() {
    super.onInit();
    final argument = Get.arguments;
    if (_trip == null && argument is Trip) {
      _trip = argument;
    }
    unawaited(load());
  }

  @override
  void onClose() {
    _timer?.cancel();
    super.onClose();
  }

  List<RoutePoint> get points => playback.value?.points ?? const [];

  DateTime? get startAt => points.firstOrNull?.recordedAt ?? _trip?.startTime;
  DateTime? get endAt => points.lastOrNull?.recordedAt ?? _trip?.endTime;

  /// The highest speed limit the timeline mentions, else [defaultSpeedLimitKmh].
  double get speedLimitKmh {
    final limits = (playback.value?.events ?? const <TripTimelineEvent>[])
        .map((event) => event.speedLimitKmh)
        .whereType<double>();
    return limits.isEmpty
        ? defaultSpeedLimitKmh
        : limits.reduce((a, b) => a > b ? a : b);
  }

  double? get maxSpeedKmh {
    final fromTrip = _trip?.maxSpeedKmh;
    if (fromTrip != null) {
      return fromTrip;
    }
    final speeds = points.map((p) => p.speedKmh).whereType<double>();
    return speeds.isEmpty ? null : speeds.reduce((a, b) => a > b ? a : b);
  }

  /// Stops of at least two minutes (M13), from the timeline.
  List<TripTimelineEvent> get stops => [
    for (final event in playback.value?.events ?? const <TripTimelineEvent>[])
      if (event.type == 'STOP_STARTED' &&
          event.latitude != null &&
          event.longitude != null &&
          (event.durationSeconds ?? 0) >= minStop.inSeconds)
        event,
  ];

  int get stopCount => _trip?.stopCount ?? stops.length;

  /// The track cut into stretches of one style: by speed band, and a dashed gap where the signal was lost for more
  /// than 10 minutes.
  List<RouteSegment> get segments {
    final list = points;
    if (list.length < 2) {
      return const [];
    }
    final limit = speedLimitKmh;
    SegmentKind kindOf(RoutePoint point) {
      final speed = point.speedKmh ?? 0;
      if (speed > limit) {
        return SegmentKind.fast;
      }
      return speed < 20 ? SegmentKind.slow : SegmentKind.normal;
    }

    final result = <RouteSegment>[];
    var current = <RoutePoint>[list.first];
    var kind = kindOf(list.first);
    for (var i = 1; i < list.length; i++) {
      final previous = list[i - 1];
      final point = list[i];
      final a = previous.recordedAt;
      final b = point.recordedAt;
      if (a != null && b != null && b.difference(a) > gapLimit) {
        result.add(RouteSegment(kind, current));
        result.add(RouteSegment(SegmentKind.gap, [previous, point]));
        current = [point];
        kind = kindOf(point);
        continue;
      }
      final next = kindOf(point);
      current.add(point);
      if (next != kind) {
        result.add(RouteSegment(kind, current));
        current = [point];
        kind = next;
      }
    }
    if (current.length > 1) {
      result.add(RouteSegment(kind, current));
    }
    return result;
  }

  /// The point under the cursor.
  RoutePoint? get currentPoint {
    final list = points;
    if (list.isEmpty) {
      return null;
    }
    final start = startAt;
    final end = endAt;
    if (start == null || end == null || !end.isAfter(start)) {
      return list[(progress.value * (list.length - 1)).round()];
    }
    final target = start.add(end.difference(start) * progress.value);
    var low = 0;
    var high = list.length - 1;
    while (low < high) {
      final middle = (low + high) ~/ 2;
      final at = list[middle].recordedAt;
      if (at == null || at.isBefore(target)) {
        low = middle + 1;
      } else {
        high = middle;
      }
    }
    return list[low];
  }

  DateTime? get currentTime {
    final start = startAt;
    final end = endAt;
    if (start == null || end == null) {
      return null;
    }
    return start.add(end.difference(start) * progress.value);
  }

  Future<void> load() async {
    final current = _trip;
    if (current == null) {
      return;
    }
    status.value = ViewStatus.loading;
    failure.value = null;
    try {
      final loaded = await _repository.getPlayback(
        current.id,
        limit: maxPoints,
      );
      playback.value = TripPlayback(
        points: _sorted(loaded.points),
        events: loaded.events,
        truncated: loaded.truncated,
      );
      status.value = loaded.points.isEmpty
          ? ViewStatus.empty
          : ViewStatus.success;
      await _save(current.id);
      if (loaded.points.isNotEmpty) {
        play();
      }
    } on AppFailure catch (error) {
      final cached = _read(current.id);
      if (cached != null) {
        playback.value = cached;
        status.value = ViewStatus.success;
        failure.value = error;
        return;
      }
      failure.value = error;
      status.value = ViewStatus.error;
    }
  }

  bool get needsConnection =>
      status.value == ViewStatus.error &&
      (failure.value?.kind == FailureKind.network ||
          failure.value?.kind == FailureKind.timeout);

  void play() {
    if (points.isEmpty) {
      return;
    }
    if (progress.value >= 1) {
      progress.value = 0;
    }
    playing.value = true;
    _timer?.cancel();
    _timer = Timer.periodic(tick, (_) => _advance());
  }

  void pause() {
    playing.value = false;
    _timer?.cancel();
  }

  void togglePlay() => playing.value ? pause() : play();

  /// ×1 → ×2 → ×4 → ×8 → ×1.
  void cycleSpeed() {
    final index = speeds.indexOf(speed.value);
    speed.value = speeds[(index + 1) % speeds.length];
  }

  void seek(double value) => progress.value = value.clamp(0, 1).toDouble();

  void _advance() {
    final start = startAt;
    final end = endAt;
    final total = start == null || end == null
        ? 0
        : end.difference(start).inMilliseconds;
    if (total <= 0) {
      progress.value = 1;
      pause();
      return;
    }
    final step = tick.inMilliseconds * secondsPerSecond * speed.value / total;
    final next = progress.value + step;
    if (next >= 1) {
      progress.value = 1;
      pause();
    } else {
      progress.value = next;
    }
  }

  static List<RoutePoint> _sorted(List<RoutePoint> list) {
    final copy = [...list];
    copy.sort(
      (a, b) =>
          (a.recordedAt ?? DateTime(0)).compareTo(b.recordedAt ?? DateTime(0)),
    );
    return copy;
  }

  // ---- offline: the last five routes.

  static const _indexKey = 'routes:index';

  Future<void> _save(String tripId) async {
    final value = playback.value;
    if (value == null) {
      return;
    }
    final now = DateTime.now().toUtc();
    await _cache.write('route:$tripId', {
      'truncated': value.truncated,
      'points': [
        for (final p in value.points)
          [
            p.latitude,
            p.longitude,
            p.speedKmh,
            p.recordedAt?.toIso8601String(),
          ],
      ],
      'stops': [
        for (final s in stops)
          [s.latitude, s.longitude, s.durationSeconds, s.at?.toIso8601String()],
      ],
    }, now);
    final index = [
      tripId,
      for (final id in (_cache.read(_indexKey)?.data['ids'] as List? ?? []))
        if (id is String && id != tripId) id,
    ];
    for (final old in index.skip(cachedRoutes)) {
      await _cache.delete('route:$old');
    }
    await _cache.write(_indexKey, {
      'ids': index.take(cachedRoutes).toList(),
    }, now);
  }

  TripPlayback? _read(String tripId) {
    final entry = _cache.read('route:$tripId');
    if (entry == null) {
      return null;
    }
    try {
      DateTime? date(Object? value) =>
          value is String ? DateTime.tryParse(value) : null;
      return TripPlayback(
        truncated: entry.data['truncated'] as bool? ?? false,
        points: [
          for (final p in entry.data['points'] as List)
            RoutePoint(
              latitude: ((p as List)[0] as num).toDouble(),
              longitude: (p[1] as num).toDouble(),
              speedKmh: (p[2] as num?)?.toDouble(),
              recordedAt: date(p[3]),
            ),
        ],
        events: [
          for (final s in entry.data['stops'] as List? ?? const [])
            TripTimelineEvent(
              type: 'STOP_STARTED',
              latitude: ((s as List)[0] as num?)?.toDouble(),
              longitude: (s[1] as num?)?.toDouble(),
              durationSeconds: (s[2] as num?)?.toDouble(),
              at: date(s[3]),
            ),
        ],
      );
    } on Object {
      return null;
    }
  }
}
