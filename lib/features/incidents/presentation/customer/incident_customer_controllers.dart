import 'dart:async';

import 'package:get/get.dart';

import '../../../../core/cache/cache_store.dart';
import '../../../../core/connectivity/connectivity_service.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/state/view_status.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/incident.dart';
import '../../domain/repositories/incident_repository.dart';

const _closed = {
  IncidentStatus.resolved,
  IncidentStatus.closed,
  IncidentStatus.falsePositive,
};

bool isIncidentOpen(Incident incident) => !_closed.contains(incident.status);

bool isTheftIncident(Incident incident) =>
    incident.incidentType.toUpperCase().contains('THEFT');

int _severityRank(String? severity) => switch (severity?.toUpperCase()) {
  'CRITICAL' => 0,
  'HIGH' => 1,
  'MEDIUM' => 2,
  'LOW' => 3,
  _ => 4,
};

enum IncidentTab { all, open, closed }

/// M17: the company's incidents of the last [window], open ones first (theft, then severity, then newest), then the
/// closed ones, newest first. Polled every [pollInterval] while the screen is open (no incident events on the socket).
class IncidentsFeedController extends GetxController {
  IncidentsFeedController({
    IncidentRepository? repository,
    AuthController? auth,
    CacheStore? cache,
    ConnectivityService? connectivity,
    DateTime Function()? clock,
    this.pollInterval = const Duration(seconds: 30),
  }) : _injectedRepository = repository,
       _injectedAuth = auth,
       _injectedCache = cache,
       _injectedConnectivity = connectivity,
       _clock = clock ?? DateTime.now;

  static const pageSize = 30;
  static const window = Duration(days: 90);

  final Duration pollInterval;
  final IncidentRepository? _injectedRepository;
  final AuthController? _injectedAuth;
  final CacheStore? _injectedCache;
  final ConnectivityService? _injectedConnectivity;
  final DateTime Function() _clock;

  IncidentRepository get _repository =>
      _injectedRepository ?? Get.find<IncidentRepository>();
  AuthController get _auth => _injectedAuth ?? Get.find<AuthController>();
  CacheStore get _cache => _injectedCache ?? Get.find<CacheStore>();
  ConnectivityService get _connectivity =>
      _injectedConnectivity ?? Get.find<ConnectivityService>();

  final items = <Incident>[].obs;
  final status = ViewStatus.idle.obs;
  final failure = Rxn<AppFailure>();
  final offline = false.obs;
  final lastSync = Rxn<DateTime>();
  final tab = IncidentTab.all.obs;
  final hasMore = false.obs;

  /// The current time, every minute, for «منذ X د» (M17 rule 3).
  final now = DateTime.now().obs;

  Timer? _poll;
  Timer? _ticker;
  int _page = 0;
  Future<void>? _inFlight;

  List<Incident> get open {
    final list = items.where(isIncidentOpen).toList();
    list.sort((a, b) {
      final theft = (isTheftIncident(a) ? 0 : 1).compareTo(
        isTheftIncident(b) ? 0 : 1,
      );
      if (theft != 0) {
        return theft;
      }
      final severity = _severityRank(a.severity)
          .compareTo(_severityRank(b.severity));
      if (severity != 0) {
        return severity;
      }
      return (b.detectedAt ?? DateTime(0)).compareTo(
        a.detectedAt ?? DateTime(0),
      );
    });
    return list;
  }

  List<Incident> get closed {
    final list = items.where((i) => !isIncidentOpen(i)).toList();
    list.sort(
      (a, b) => (b.closedAt ?? b.updatedAt ?? b.detectedAt ?? DateTime(0))
          .compareTo(a.closedAt ?? a.updatedAt ?? a.detectedAt ?? DateTime(0)),
    );
    return list;
  }

  @override
  void onInit() {
    super.onInit();
    offline.value = !_connectivity.online.value;
    _restoreCache();
    _poll = Timer.periodic(pollInterval, (_) {
      if (!offline.value) {
        unawaited(load());
      }
    });
    _ticker = Timer.periodic(
      const Duration(minutes: 1),
      (_) => now.value = _clock(),
    );
    unawaited(load());
  }

  @override
  void onClose() {
    _poll?.cancel();
    _ticker?.cancel();
    super.onClose();
  }

  Future<void> load() =>
      _inFlight ??= _load().whenComplete(() => _inFlight = null);

  Future<void> _load() async {
    status.value = items.isEmpty ? ViewStatus.loading : ViewStatus.refreshing;
    try {
      final page = await _repository.listIncidents(_query(0));
      items.assignAll(page.items);
      hasMore.value = page.hasNext;
      _page = 0;
      offline.value = false;
      failure.value = null;
      lastSync.value = _clock().toUtc();
      now.value = _clock();
      status.value = items.isEmpty ? ViewStatus.empty : ViewStatus.success;
      await _saveCache();
    } on AppFailure catch (error) {
      failure.value = error;
      offline.value =
          error.kind == FailureKind.network ||
          error.kind == FailureKind.timeout;
      status.value = items.isEmpty ? ViewStatus.error : ViewStatus.success;
    }
  }

  Future<void> loadMore() async {
    if (!hasMore.value || offline.value) {
      return;
    }
    try {
      final page = await _repository.listIncidents(_query(_page + 1));
      final known = {for (final i in items) i.id};
      items.addAll(page.items.where((i) => !known.contains(i.id)));
      hasMore.value = page.hasNext;
      _page++;
    } on AppFailure catch (error) {
      failure.value = error;
    }
  }

  IncidentQuery _query(int page) => IncidentQuery(
    from: _clock().toUtc().subtract(window).toIso8601String(),
    page: page,
    size: pageSize,
  );

  String? get _cacheKey {
    final user = _auth.current?.user;
    return user == null
        ? null
        : 'incidents:${user.id}:${user.companyId ?? '-'}';
  }

  void _restoreCache() {
    final key = _cacheKey;
    final entry = key == null ? null : _cache.read(key);
    if (entry == null) {
      return;
    }
    try {
      items.assignAll([
        for (final json in entry.data['items'] as List)
          _fromJson(json as Map<String, dynamic>),
      ]);
      lastSync.value = entry.savedAt;
      status.value = items.isEmpty ? ViewStatus.empty : ViewStatus.success;
    } on Object {
      // An older cache: load fresh data instead.
    }
  }

  Future<void> _saveCache() async {
    final key = _cacheKey;
    if (key == null) {
      return;
    }
    await _cache.write(key, {
      'items': [for (final incident in items) _toJson(incident)],
    }, _clock().toUtc());
  }

  static Map<String, dynamic> _toJson(Incident i) => {
    'id': i.id,
    'incidentNumber': i.incidentNumber,
    'incidentType': i.incidentType,
    'typeName': i.typeName,
    'status': i.statusRaw,
    'severity': i.severity,
    'vehicleId': i.vehicleId,
    'detectedAt': i.detectedAt?.toIso8601String(),
    'closedAt': i.closedAt?.toIso8601String(),
    'resolution': i.resolution,
  };

  static Incident _fromJson(Map<String, dynamic> json) {
    DateTime? date(String key) =>
        json[key] is String ? DateTime.tryParse(json[key] as String) : null;
    return Incident(
      id: json['id'] as String,
      incidentNumber: json['incidentNumber'] as String?,
      incidentType: json['incidentType'] as String? ?? '',
      typeName: json['typeName'] as String?,
      status: IncidentStatus.fromRaw(json['status'] as String?),
      statusRaw: json['status'] as String?,
      severity: json['severity'] as String?,
      vehicleId: json['vehicleId'] as String?,
      detectedAt: date('detectedAt'),
      closedAt: date('closedAt'),
      resolution: json['resolution'] as String?,
    );
  }
}

/// M18 for a customer: one incident, refreshed every [pollInterval] while open. A 404 is «not available».
class CustomerIncidentController extends GetxController {
  CustomerIncidentController({
    IncidentRepository? repository,
    this.pollInterval = const Duration(seconds: 30),
    String? initialId,
  }) : _injectedRepository = repository,
       _id = initialId;

  final Duration pollInterval;
  final IncidentRepository? _injectedRepository;
  String? _id;

  IncidentRepository get _repository =>
      _injectedRepository ?? Get.find<IncidentRepository>();

  final incident = Rxn<Incident>();
  final status = ViewStatus.idle.obs;
  final failure = Rxn<AppFailure>();
  Timer? _poll;

  bool get notFound => failure.value?.kind == FailureKind.notFound;

  @override
  void onInit() {
    super.onInit();
    final argument = Get.arguments;
    if (_id == null && argument is String) {
      _id = argument;
    }
    unawaited(load());
    _poll = Timer.periodic(pollInterval, (_) => unawaited(load()));
  }

  @override
  void onClose() {
    _poll?.cancel();
    super.onClose();
  }

  Future<void> load() async {
    final id = _id;
    if (id == null) {
      return;
    }
    if (incident.value == null) {
      status.value = ViewStatus.loading;
    }
    try {
      incident.value = await _repository.getIncident(id);
      failure.value = null;
      status.value = ViewStatus.success;
    } on AppFailure catch (error) {
      failure.value = error;
      if (incident.value == null || error.kind == FailureKind.notFound) {
        status.value = ViewStatus.error;
      }
    }
  }
}
