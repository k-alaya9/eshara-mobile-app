import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive_io.dart';

import '../domain/offline_map.dart';

/// What the phone holds: the installed country maps, the unzipped style pack and the user's «Wi-Fi only» choice.
class MapIndex {
  const MapIndex({
    this.countries = const {},
    this.style,
    this.wifiOnly = true,
    this.lastCheck,
  });

  final Map<String, InstalledMap> countries;
  final InstalledStyle? style;
  final bool wifiOnly;

  /// The last update check (the guide: at app start and once a day).
  final DateTime? lastCheck;

  MapIndex copyWith({
    Map<String, InstalledMap>? countries,
    InstalledStyle? style,
    bool clearStyle = false,
    bool? wifiOnly,
    DateTime? lastCheck,
  }) => MapIndex(
    countries: countries ?? this.countries,
    style: clearStyle ? null : style ?? this.style,
    wifiOnly: wifiOnly ?? this.wifiOnly,
    lastCheck: lastCheck ?? this.lastCheck,
  );

  static MapIndex fromJson(Object? raw) {
    if (raw is! Map) {
      return const MapIndex();
    }
    final countries = <String, InstalledMap>{};
    final rows = raw['countries'];
    if (rows is List) {
      for (final row in rows) {
        final map = InstalledMap.tryFrom(row);
        if (map != null) {
          countries[map.code] = map;
        }
      }
    }
    return MapIndex(
      countries: countries,
      style: InstalledStyle.tryFrom(raw['style']),
      wifiOnly: raw['wifiOnly'] != false,
      lastCheck: DateTime.tryParse('${raw['lastCheck']}'),
    );
  }

  Map<String, Object?> toJson() => {
    'countries': [for (final c in countries.values) c.toJson()],
    'style': style?.toJson(),
    'wifiOnly': wifiOnly,
    'lastCheck': lastCheck?.toUtc().toIso8601String(),
  };
}

/// The maps folder in the app's own storage (the application support directory). Map data is public OpenStreetMap
/// data, so it is kept across sign-outs and accounts. Not done yet: excluding the folder from iCloud backup on iOS
/// (`NSURLIsExcludedFromBackupKey` needs a small native call).
class OfflineMapStore {
  OfflineMapStore(this.root);

  final Directory root;

  File get _indexFile => File('${root.path}/index.json');

  /// `SY-2026.11.15-1.mbtiles`.
  File tilesFile(String code, String version) =>
      File('${root.path}/${_safe(code)}-${_safe(version)}.mbtiles');

  File styleZip(String version) =>
      File('${root.path}/style-${_safe(version)}.zip');

  Directory styleFolder(String folderName) =>
      Directory('${root.path}/$folderName');

  String styleFolderName(String version) => 'style-${_safe(version)}';

  Future<MapIndex> load() async {
    try {
      if (!await _indexFile.exists()) {
        return const MapIndex();
      }
      return MapIndex.fromJson(jsonDecode(await _indexFile.readAsString()));
    } on Object {
      return const MapIndex();
    }
  }

  /// Written to a temporary file and renamed, so a crash never leaves half an index.
  Future<void> save(MapIndex index) async {
    await root.create(recursive: true);
    final temp = File('${_indexFile.path}.tmp');
    await temp.writeAsString(jsonEncode(index.toJson()), flush: true);
    await temp.rename(_indexFile.path);
  }

  /// Unzips a verified style pack into its own folder, replacing a half-made one.
  Future<Directory> unzipStyle(File zip, String version) async {
    final folder = styleFolder(styleFolderName(version));
    final temp = Directory('${folder.path}.tmp');
    if (await temp.exists()) {
      await temp.delete(recursive: true);
    }
    final zipPath = zip.path;
    final tempPath = temp.path;
    await Isolate.run(() => extractFileToDisk(zipPath, tempPath));
    if (await folder.exists()) {
      await folder.delete(recursive: true);
    }
    await temp.rename(folder.path);
    await zip.delete();
    return folder;
  }

  /// Deletes every file and folder the [index] does not use, except the `.part` files in [keepParts] (downloads that
  /// can still resume). Called after a swap and after an update check.
  Future<void> cleanUp(
    MapIndex index, {
    Set<String> keepParts = const {},
  }) async {
    if (!await root.exists()) {
      return;
    }
    final keep = <String>{
      'index.json',
      for (final c in index.countries.values) c.fileName,
      if (index.style != null) index.style!.folderName,
      ...keepParts,
    };
    await for (final entity in root.list()) {
      final name = entity.uri.pathSegments.where((s) => s.isNotEmpty).last;
      if (keep.contains(name)) {
        continue;
      }
      try {
        await entity.delete(recursive: true);
      } on FileSystemException {
        // In use or already gone: the next clean-up tries again.
      }
    }
  }

  static String _safe(String value) =>
      value.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
}
