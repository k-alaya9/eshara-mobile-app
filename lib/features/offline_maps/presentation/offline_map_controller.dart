import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/state/view_status.dart';
import '../data/map_remote_data_source.dart';
import '../data/offline_base_map.dart';
import '../data/offline_map_store.dart';
import '../data/resumable_downloader.dart';
import '../domain/offline_map.dart';

/// What the running download is doing.
enum MapTaskStage { style, tiles, verifying, installing }

class MapTask {
  const MapTask({
    required this.code,
    required this.stage,
    this.received = 0,
    this.total = 0,
  });

  final String code;
  final MapTaskStage stage;
  final int received;
  final int total;

  double? get fraction => total <= 0 ? null : (received / total).clamp(0, 1);

  MapTask copyWith({MapTaskStage? stage, int? received, int? total}) => MapTask(
    code: code,
    stage: stage ?? this.stage,
    received: received ?? this.received,
    total: total ?? this.total,
  );
}

/// Why a download did not finish, for the country row.
enum MapTaskError {
  /// Cut by the network or the server; the `.part` stays and resumes.
  interrupted,
  checksumMismatch,
  noSpace,

  /// The published map is PMTiles, which this app version cannot read.
  unsupportedFormat,

  /// No style pack is published yet (`style: null` / `MAP-009`).
  noStyle,

  /// `MAP-009`: the country has no published map any more.
  notPublished,
  forbidden,
}

/// Why [OfflineMapController.download] did not start.
enum MapStartResult { started, busy, needsWifi, offline }

/// Offline maps (maps guide 2026-11-17): the countries the server publishes, the maps on the phone, one download at
/// a time, the update check at start and once a day, and [base], the map that [MapView] draws.
///
/// The map in use is never touched by a download: the new file is verified, swapped in, and only then the old one is
/// deleted. With no map on the phone the map screens draw the vehicles on a plain background.
class OfflineMapController extends GetxService {
  OfflineMapController({
    required this._remote,
    required this._downloader,
    Future<OfflineMapStore> Function()? store,
    Future<bool> Function()? onWifi,
    Future<bool> Function()? online,
    Future<OfflineBaseMap> Function(OfflineMapStore store, MapIndex index)?
    openBase,
    DateTime Function()? clock,
  }) : _storeFactory = store ?? _defaultStore,
       _onWifi = onWifi ?? _defaultOnWifi,
       _online = online ?? _defaultOnline,
       _openBase = openBase ?? _defaultOpenBase,
       _clock = clock ?? DateTime.now;

  final MapRemoteDataSource _remote;
  final ResumableDownloader _downloader;
  final Future<OfflineMapStore> Function() _storeFactory;
  final Future<bool> Function() _onWifi;
  final Future<bool> Function() _online;
  final Future<OfflineBaseMap> Function(OfflineMapStore, MapIndex) _openBase;
  final DateTime Function() _clock;

  static const checkInterval = Duration(hours: 24);

  OfflineMapStore? _store;
  Future<void>? _ready;

  /// The maps on the phone and the «Wi-Fi only» choice.
  final index = const MapIndex().obs;

  /// The map drawn under the vehicles; null until a country is installed (or when it could not be opened).
  final base = Rxn<OfflineBaseMap>();

  /// `GET /countries`, for the offline maps screen.
  final countries = <MapCountry>[].obs;
  final countriesStatus = ViewStatus.idle.obs;
  final countriesFailure = Rxn<AppFailure>();

  /// The user has no `MAP_READ` (403): the screen says so and nothing is retried.
  final forbidden = false.obs;

  /// The latest manifest read per country.
  final manifests = <String, MapManifest>{}.obs;

  /// Bytes already on the phone for an unfinished download, per country.
  final paused = <String, int>{}.obs;

  final task = Rxn<MapTask>();
  final errors = <String, MapTaskError>{}.obs;

  CancelToken? _cancel;
  Timer? _timer;

  bool get hasMap => index.value.countries.isNotEmpty;

  /// A country whose published version differs from the one on the phone (newer or older: a rollback counts).
  bool updateAvailable(String code) {
    final installed = index.value.countries[code];
    final manifest = manifests[code];
    return installed != null &&
        manifest != null &&
        manifest.tiles.version != installed.version;
  }

  @override
  void onInit() {
    super.onInit();
    _ready = _load();
  }

  @override
  void onClose() {
    stop();
    unawaited(base.value?.close());
    super.onClose();
  }

  Future<void> ready() => _ready ?? Future<void>.value();

  Future<void> _load() async {
    try {
      final store = _store = await _storeFactory();
      index.value = await store.load();
      await _reopenBase();
    } on Object {
      // No storage: offline maps are unavailable, the rest of the app works.
    }
  }

  /// Signed in: check for updates now, then every hour whether a day has passed. Resumes a download the user
  /// started earlier when the network allows it.
  Future<void> start() async {
    await ready();
    if (_store == null) {
      return; // No storage: nothing to keep up to date.
    }
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(hours: 1), (_) {
      unawaited(checkForUpdates());
    });
    await checkForUpdates();
  }

  /// Signed out: the token is gone, so the running download stops (its `.part` stays for the next session).
  void stop() {
    _timer?.cancel();
    _timer = null;
    cancel();
  }

  // ------------------------------------------------------------------ countries

  Future<void> loadCountries() async {
    await ready();
    countriesStatus.value = countries.isEmpty
        ? ViewStatus.loading
        : ViewStatus.refreshing;
    try {
      final list = await _remote.countries();
      countries.assignAll(list);
      forbidden.value = false;
      countriesFailure.value = null;
      countriesStatus.value = list.isEmpty
          ? ViewStatus.empty
          : ViewStatus.success;
      await _refreshPaused();
    } on AppFailure catch (failure) {
      forbidden.value = failure.kind == FailureKind.forbidden;
      countriesFailure.value = failure;
      countriesStatus.value = ViewStatus.error;
    }
  }

  // ------------------------------------------------------------------ settings

  Future<void> setWifiOnly(bool value) async {
    await _saveIndex(index.value.copyWith(wifiOnly: value));
  }

  // ------------------------------------------------------------------ download

  /// Starts (or resumes) the download of [code]. [overrideWifi] is the user's «download on mobile data anyway».
  Future<MapStartResult> download(
    String code, {
    bool overrideWifi = false,
  }) async {
    await ready();
    if (task.value != null) {
      return MapStartResult.busy;
    }
    if (!await _online()) {
      return MapStartResult.offline;
    }
    if (index.value.wifiOnly && !overrideWifi && !await _onWifi()) {
      return MapStartResult.needsWifi;
    }
    unawaited(_run(code));
    return MapStartResult.started;
  }

  /// Stops the running download. The `.part` stays, so the next start resumes it.
  void cancel() {
    _cancel?.cancel('stopped by the user');
  }

  Future<void> _run(String code) async {
    final store = _store;
    if (store == null) {
      return;
    }
    errors.remove(code);
    task.value = MapTask(code: code, stage: MapTaskStage.tiles);
    final cancel = _cancel = CancelToken();
    try {
      final manifest = await _remote.manifest(code);
      manifests[code] = manifest;
      if (!manifest.format.supported) {
        errors[code] = MapTaskError.unsupportedFormat;
        return;
      }
      final style = manifest.style;
      if (style == null) {
        errors[code] = MapTaskError.noStyle;
        return;
      }
      // The style pack first: it is shared, and a country map is useless without it.
      if (index.value.style?.version != style.version) {
        final zip = store.styleZip(style.version);
        task.value = MapTask(
          code: code,
          stage: MapTaskStage.style,
          total: style.sizeBytes,
        );
        await _downloader.download(
          style,
          zip,
          cancelToken: cancel,
          onProgress: (received, total) => task.value = task.value?.copyWith(
            received: received,
            total: total,
          ),
        );
        task.value = task.value?.copyWith(stage: MapTaskStage.installing);
        await store.unzipStyle(zip, style.version);
        await _saveIndex(
          index.value.copyWith(
            style: InstalledStyle(
              version: style.version,
              sha256: style.sha256,
              folderName: store.styleFolderName(style.version),
            ),
          ),
        );
      }
      final installed = index.value.countries[code];
      if (installed?.version != manifest.tiles.version ||
          installed?.sha256 != manifest.tiles.sha256) {
        final target = store.tilesFile(code, manifest.tiles.version);
        task.value = MapTask(
          code: code,
          stage: MapTaskStage.tiles,
          total: manifest.tiles.sizeBytes,
        );
        await _downloader.download(
          manifest.tiles,
          target,
          cancelToken: cancel,
          onProgress: (received, total) {
            final stage = received >= total
                ? MapTaskStage.verifying
                : MapTaskStage.tiles;
            task.value = task.value?.copyWith(
              stage: stage,
              received: received,
              total: total,
            );
          },
        );
        task.value = task.value?.copyWith(stage: MapTaskStage.installing);
        await _saveIndex(
          index.value.copyWith(
            countries: {
              ...index.value.countries,
              code: InstalledMap.of(manifest, target.uri.pathSegments.last),
            },
          ),
        );
      }
      // Swap: the new files are in the index; open them, then delete what is no longer used.
      await _reopenBase();
      await _cleanUp(fromTask: true);
    } on MapDownloadException catch (error) {
      errors[code] = switch (error.error) {
        MapDownloadError.checksumMismatch => MapTaskError.checksumMismatch,
        MapDownloadError.noSpace => MapTaskError.noSpace,
        MapDownloadError.versionGone => MapTaskError.interrupted,
        MapDownloadError.failure =>
          error.failure?.kind == FailureKind.forbidden
              ? MapTaskError.forbidden
              : MapTaskError.interrupted,
      };
      if (error.failure?.kind == FailureKind.cancelled) {
        errors.remove(code);
      }
      if (error.error == MapDownloadError.versionGone) {
        // Two publishes since the manifest was read: the next attempt reads it again.
        manifests.remove(code);
      }
    } on AppFailure catch (failure) {
      errors[code] = switch (failure) {
        AppFailure(kind: FailureKind.forbidden) => MapTaskError.forbidden,
        AppFailure(code: 'MAP-009') => MapTaskError.notPublished,
        AppFailure(kind: FailureKind.cancelled) => MapTaskError.interrupted,
        _ => MapTaskError.interrupted,
      };
      if (failure.kind == FailureKind.cancelled) {
        errors.remove(code);
      }
    } on Object {
      errors[code] = MapTaskError.interrupted;
    } finally {
      if (identical(_cancel, cancel)) {
        _cancel = null;
      }
      task.value = null;
      await _refreshPaused();
    }
  }

  /// Removes a country from the phone. With no country left, the style pack goes too.
  Future<void> delete(String code) async {
    await ready();
    if (task.value?.code == code) {
      cancel();
    }
    final countries = {...index.value.countries}..remove(code);
    await _saveIndex(
      index.value.copyWith(countries: countries, clearStyle: countries.isEmpty),
    );
    await _reopenBase();
    final store = _store;
    if (store != null) {
      final manifest = manifests[code];
      if (manifest != null) {
        await _deleteQuietly(
          ResumableDownloader.partOf(
            store.tilesFile(code, manifest.tiles.version),
          ),
        );
      }
    }
    errors.remove(code);
    await _cleanUp();
    await _refreshPaused();
  }

  // ------------------------------------------------------------------ updates

  /// Reads the manifest of every country on the phone, at most once a day unless [force]. A different version
  /// (newer or a rollback) is downloaded at once on Wi-Fi (or on any network when «Wi-Fi only» is off); otherwise
  /// the screen shows «update available».
  Future<void> checkForUpdates({bool force = false}) async {
    await ready();
    final last = index.value.lastCheck;
    if (!force && last != null && _clock().difference(last) < checkInterval) {
      return;
    }
    if (!hasMap || !await _online()) {
      return;
    }
    final stale = <String>[];
    for (final code in index.value.countries.keys) {
      try {
        final manifest = await _remote.manifest(code);
        manifests[code] = manifest;
        final installed = index.value.countries[code]!;
        if (manifest.tiles.version != installed.version ||
            manifest.style?.version != index.value.style?.version) {
          stale.add(code);
        }
      } on AppFailure catch (failure) {
        if (failure.kind == FailureKind.forbidden) {
          forbidden.value = true;
          return;
        }
        // MAP-009 (unpublished) or a network failure: keep the map on the phone and try again later.
      }
    }
    await _saveIndex(index.value.copyWith(lastCheck: _clock()));
    await _cleanUp();
    await _refreshPaused();
    for (final code in stale) {
      if (!manifests[code]!.format.supported) {
        continue;
      }
      final result = await download(code);
      if (result != MapStartResult.started) {
        break; // Not on Wi-Fi, or busy: the screen offers the update.
      }
      // One at a time: wait for this one before the next.
      while (task.value != null) {
        await task.stream.firstWhere((t) => t == null);
      }
    }
  }

  // ------------------------------------------------------------------ helpers

  Future<void> _saveIndex(MapIndex value) async {
    index.value = value;
    await _store?.save(value);
  }

  Future<void> _reopenBase() async {
    final store = _store;
    final old = base.value;
    if (store == null || !hasMap || index.value.style == null) {
      base.value = null;
    } else {
      try {
        base.value = await _openBase(store, index.value);
      } on Object {
        base.value = null;
      }
    }
    if (old != null) {
      // The map on screen may still be reading the old files for a frame or two.
      unawaited(Future<void>.delayed(const Duration(seconds: 5), old.close));
    }
  }

  /// Keeps the files in use and the `.part` of each country's current manifest version; deletes the rest. Skipped
  /// while a download writes, unless that download itself asks ([fromTask]) after its swap.
  Future<void> _cleanUp({bool fromTask = false}) async {
    final store = _store;
    if (store == null || (task.value != null && !fromTask)) {
      return;
    }
    final keep = <String>{
      for (final entry in manifests.entries)
        '${store.tilesFile(entry.key, entry.value.tiles.version).uri.pathSegments.last}.part',
      for (final manifest in manifests.values)
        if (manifest.style != null)
          '${store.styleZip(manifest.style!.version).uri.pathSegments.last}.part',
    };
    await store.cleanUp(index.value, keepParts: keep);
  }

  Future<void> _refreshPaused() async {
    final store = _store;
    if (store == null) {
      return;
    }
    final result = <String, int>{};
    final versions = <String, String>{
      for (final c in countries) c.code: c.version,
      for (final m in manifests.values) m.country.code: m.tiles.version,
    };
    for (final MapEntry(key: code, value: version) in versions.entries) {
      final part = ResumableDownloader.partOf(store.tilesFile(code, version));
      if (await part.exists()) {
        result[code] = await part.length();
      }
    }
    paused.assignAll(result);
  }

  static Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } on FileSystemException {
      // Already gone.
    }
  }

  static Future<OfflineMapStore> _defaultStore() async {
    final support = await getApplicationSupportDirectory();
    final root = Directory('${support.path}/maps');
    await root.create(recursive: true);
    return OfflineMapStore(root);
  }

  static Future<bool> _defaultOnWifi() async {
    final results = await Connectivity().checkConnectivity();
    return results.contains(ConnectivityResult.wifi) ||
        results.contains(ConnectivityResult.ethernet);
  }

  static Future<bool> _defaultOnline() async {
    final results = await Connectivity().checkConnectivity();
    return results.any((r) => r != ConnectivityResult.none);
  }

  static Future<OfflineBaseMap> _defaultOpenBase(
    OfflineMapStore store,
    MapIndex index,
  ) => OfflineBaseMap.open(
    root: store.root,
    styleFolder: store.styleFolder(index.style!.folderName),
    maps: index.countries.values.toList(),
  );
}
