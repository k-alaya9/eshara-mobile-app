import 'dart:async';

import 'package:get/get.dart';

import '../../../core/cache/cache_store.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/state/view_status.dart';
import '../../auth/presentation/controllers/auth_controller.dart';
import '../../fleet/presentation/controllers/fleet_controller.dart';
import '../domain/maintenance.dart';

/// M21: the maintenance plans of the company's vehicles in three tabs (overdue, due, upcoming), and the vehicle
/// documents and driver licences that run out within 30 days.
///
/// No endpoint lists plans across vehicles, so the plans of each vehicle of the fleet are read, [parallel] at a time
/// and at most [maxVehicles] (the web does the same). A vehicle whose plans cannot be read is left out and the screen
/// says the list is partial. The last answer is kept in the encrypted cache for offline use.
class MaintenanceBoardController extends GetxController {
  MaintenanceBoardController({
    MaintenanceRepository? repository,
    FleetController? fleet,
    AuthController? auth,
    CacheStore? cache,
    DateTime Function()? clock,
    this.parallel = 6,
    this.maxVehicles = 500,
    this.initialStage,
  }) : _injectedRepository = repository,
       _injectedFleet = fleet,
       _injectedAuth = auth,
       _injectedCache = cache,
       _clock = clock ?? DateTime.now;

  static const documentWindowDays = 30;

  final int parallel;
  final int maxVehicles;
  final MaintenanceStage? initialStage;
  final MaintenanceRepository? _injectedRepository;
  final FleetController? _injectedFleet;
  final AuthController? _injectedAuth;
  final CacheStore? _injectedCache;
  final DateTime Function() _clock;

  MaintenanceRepository get _repository =>
      _injectedRepository ?? Get.find<MaintenanceRepository>();
  FleetController get _fleet => _injectedFleet ?? Get.find<FleetController>();
  AuthController get _auth => _injectedAuth ?? Get.find<AuthController>();
  CacheStore get _cache => _injectedCache ?? Get.find<CacheStore>();

  final cards = <MaintenanceCard>[].obs;
  final documents = <ExpiringItem>[].obs;
  late final stage = (initialStage ?? MaintenanceStage.overdue).obs;
  final status = ViewStatus.idle.obs;
  final failure = Rxn<AppFailure>();
  final offline = false.obs;
  final lastSync = Rxn<DateTime>();

  /// Some vehicles were not read (a failed read, or more vehicles than [maxVehicles]).
  final partial = false.obs;

  Future<void>? _inFlight;

  /// The number of plans in [of], over the whole fleet (M21 rule 3), not the ones on screen.
  int count(MaintenanceStage of) => cards.where((c) => c.stage == of).length;

  /// The plans of the open tab: the most overdue first, otherwise the closest to due first.
  List<MaintenanceCard> get visible {
    final list = cards.where((c) => c.stage == stage.value).toList()
      ..sort((a, b) {
        final byProgress = b.progress.compareTo(a.progress);
        return byProgress != 0
            ? byProgress
            : a.vehicle.plate.compareTo(b.vehicle.plate);
      });
    return list;
  }

  @override
  void onInit() {
    super.onInit();
    final argument = Get.arguments;
    if (initialStage == null && argument is MaintenanceStage) {
      stage.value = argument;
    }
    _restoreCache();
  }

  /// After the first frame: the load refreshes the shared fleet list, which other screens are drawing.
  @override
  void onReady() {
    super.onReady();
    unawaited(load());
  }

  void select(MaintenanceStage next) => stage.value = next;

  Future<void> load() =>
      _inFlight ??= _load().whenComplete(() => _inFlight = null);

  Future<void> _load() async {
    status.value = cards.isEmpty ? ViewStatus.loading : ViewStatus.refreshing;
    await _fleet.load();
    final fleet = _fleet.vehicles.values.toList()
      ..sort((a, b) => a.plate.compareTo(b.plate));
    if (fleet.isEmpty && _fleet.failure.value != null) {
      _fail(_fleet.failure.value!);
      return;
    }
    final vehicles = [
      for (final v in fleet.take(maxVehicles))
        MaintenanceVehicleRef(id: v.id, plate: v.plate, name: v.name),
    ];
    final read = <MaintenanceCard>[];
    AppFailure? firstError;
    var failed = 0;
    for (var start = 0; start < vehicles.length; start += parallel) {
      final batch = vehicles.skip(start).take(parallel);
      final answers = await Future.wait([
        for (final vehicle in batch)
          _repository
              .plansOf(vehicle)
              .then<Object>((plans) => plans, onError: (Object error) => error),
      ]);
      for (final answer in answers) {
        if (answer is List<MaintenanceCard>) {
          read.addAll(answer);
        } else {
          failed++;
          firstError ??= answer is AppFailure
              ? answer
              : const AppFailure(
                  kind: FailureKind.unknown,
                  message: 'The maintenance plans could not be read.',
                );
        }
      }
    }
    if (vehicles.isNotEmpty && failed == vehicles.length) {
      _fail(firstError!);
      return;
    }
    cards.assignAll(read);
    partial.value = failed > 0 || fleet.length > maxVehicles;
    documents.assignAll(await _documents());
    offline.value = false;
    failure.value = null;
    lastSync.value = _clock().toUtc();
    status.value = cards.isEmpty && documents.isEmpty
        ? ViewStatus.empty
        : ViewStatus.success;
    await _saveCache();
  }

  void _fail(AppFailure error) {
    failure.value = error;
    offline.value =
        error.kind == FailureKind.network || error.kind == FailureKind.timeout;
    status.value = cards.isEmpty && documents.isEmpty
        ? ViewStatus.error
        : ViewStatus.success;
  }

  /// Both lists are optional: one that cannot be read leaves its rows out (M21 `no-docs`), never the plans.
  Future<List<ExpiringItem>> _documents() async {
    final items = <ExpiringItem>[];
    try {
      items.addAll(
        await _repository.expiringVehicleDocuments(
          withinDays: documentWindowDays,
        ),
      );
    } on AppFailure {
      // No vehicle documents shown.
    }
    try {
      items.addAll(
        await _repository.expiringDriverLicences(
          today: _clock(),
          withinDays: documentWindowDays,
        ),
      );
    } on AppFailure {
      // No licences shown (no `DRIVER_READ`, say).
    }
    items.sort((a, b) => a.expiresAt.compareTo(b.expiresAt));
    return items;
  }

  String? get _cacheKey {
    final user = _auth.current?.user;
    return user == null
        ? null
        : 'maintenance:${user.id}:${user.companyId ?? '-'}';
  }

  void _restoreCache() {
    final key = _cacheKey;
    final entry = key == null ? null : _cache.read(key);
    if (entry == null) {
      return;
    }
    try {
      cards.assignAll([
        for (final json in entry.data['cards'] as List)
          _cardFromJson(json as Map<String, dynamic>),
      ]);
      documents.assignAll([
        for (final json in entry.data['documents'] as List)
          _documentFromJson(json as Map<String, dynamic>),
      ]);
      lastSync.value = entry.savedAt;
      status.value = cards.isEmpty && documents.isEmpty
          ? ViewStatus.empty
          : ViewStatus.success;
    } on Object {
      cards.clear();
      documents.clear();
    }
  }

  Future<void> _saveCache() async {
    final key = _cacheKey;
    if (key == null) {
      return;
    }
    await _cache.write(key, {
      'cards': [
        for (final c in cards)
          {
            'vehicleId': c.vehicle.id,
            'plate': c.vehicle.plate,
            'vehicleName': c.vehicle.name,
            'planId': c.planId,
            'stage': c.stage.raw,
            'name': c.name,
            'type': c.maintenanceType,
            'remainingKm': c.remainingKm,
            'remainingDays': c.remainingDays,
            'nextDueKm': c.nextDueKm,
            'nextDueDate': c.nextDueDate?.toIso8601String(),
            'intervalKm': c.intervalKm,
            'intervalDays': c.intervalDays,
          },
      ],
      'documents': [
        for (final d in documents)
          {
            'kind': d.kind.name,
            'expiresAt': d.expiresAt.toIso8601String(),
            'ownerId': d.ownerId,
            'ownerName': d.ownerName,
            'type': d.documentType,
            'number': d.number,
            'daysLeft': d.daysLeft,
          },
      ],
    }, _clock().toUtc());
  }

  static MaintenanceCard _cardFromJson(Map<String, dynamic> json) {
    DateTime? date(String key) =>
        json[key] is String ? DateTime.tryParse(json[key] as String) : null;
    double? number(String key) => (json[key] as num?)?.toDouble();
    return MaintenanceCard(
      vehicle: MaintenanceVehicleRef(
        id: json['vehicleId'] as String,
        plate: json['plate'] as String? ?? '',
        name: json['vehicleName'] as String?,
      ),
      planId: json['planId'] as String,
      stage: MaintenanceStage.fromRaw(json['stage'] as String?),
      name: json['name'] as String?,
      maintenanceType: json['type'] as String?,
      remainingKm: number('remainingKm'),
      remainingDays: (json['remainingDays'] as num?)?.toInt(),
      nextDueKm: number('nextDueKm'),
      nextDueDate: date('nextDueDate'),
      intervalKm: number('intervalKm'),
      intervalDays: (json['intervalDays'] as num?)?.toInt(),
    );
  }

  static ExpiringItem _documentFromJson(Map<String, dynamic> json) {
    return ExpiringItem(
      kind: ExpiringKind.values.byName(json['kind'] as String),
      expiresAt: DateTime.parse(json['expiresAt'] as String),
      ownerId: json['ownerId'] as String?,
      ownerName: json['ownerName'] as String?,
      documentType: json['type'] as String?,
      number: json['number'] as String?,
      daysLeft: (json['daysLeft'] as num?)?.toInt(),
    );
  }
}
