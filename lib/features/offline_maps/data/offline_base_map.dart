import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:sqflite/sqflite.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';
import 'package:vector_tile_renderer/vector_tile_renderer.dart' as vtr;

import '../domain/offline_map.dart';

/// Reads vector tiles from the installed country maps (MBTiles: SQLite, TMS rows). A tile on a border may exist in
/// two countries; the first map that has it wins. A tile none of them has is a 404, which the layer draws as empty.
class MbTilesVectorTileProvider extends VectorTileProvider {
  MbTilesVectorTileProvider(
    this._databases, {
    this.minZoom = 0,
    this.maxZoom = 14,
  });

  final List<Database> _databases;
  final int minZoom;
  final int maxZoom;

  @override
  int get maximumZoom => maxZoom;

  @override
  int get minimumZoom => minZoom;

  @override
  TileOffset get tileOffset => TileOffset.DEFAULT;

  @override
  Future<Uint8List> provide(TileIdentity tile) async {
    // MBTiles stores rows bottom-up (TMS); the map asks top-down (XYZ).
    final row = (1 << tile.z) - 1 - tile.y;
    for (final db in _databases) {
      final rows = await db.rawQuery(
        'SELECT tile_data FROM tiles WHERE zoom_level = ? AND tile_column = ? AND tile_row = ? LIMIT 1',
        [tile.z, tile.x, row],
      );
      if (rows.isEmpty) {
        continue;
      }
      final data = rows.first['tile_data'];
      if (data is Uint8List && data.isNotEmpty) {
        return _gunzipIfNeeded(data);
      }
    }
    throw ProviderException(
      message: 'no tile ${tile.key()}',
      statusCode: 404,
      retryable: Retryable.none,
    );
  }

  /// Most tile builders gzip each tile inside the MBTiles file.
  static Uint8List _gunzipIfNeeded(Uint8List data) {
    if (data.length > 2 && data[0] == 0x1f && data[1] == 0x8b) {
      return Uint8List.fromList(gzip.decode(data));
    }
    return data;
  }

  Future<void> close() async {
    for (final db in _databases) {
      await db.close();
    }
  }
}

/// Everything the map needs to draw the installed maps with no network: the style's theme, its sprites and one tile
/// provider for every vector source of the style.
class OfflineBaseMap {
  OfflineBaseMap._({
    required this.theme,
    required this.providers,
    required this.sprites,
    required this.attribution,
    required this.minZoom,
    required this.maxZoom,
    required this._provider,
  });

  final vtr.Theme theme;
  final TileProviders providers;
  final SpriteStyle? sprites;
  final String attribution;
  final int minZoom;
  final int maxZoom;
  final MbTilesVectorTileProvider _provider;

  Future<void> close() => _provider.close();

  /// Opens the installed maps of [maps] (files in [root]) with the style in [styleFolder]. Throws when the style has
  /// no `style.json` or no vector source.
  static Future<OfflineBaseMap> open({
    required Directory root,
    required Directory styleFolder,
    required List<InstalledMap> maps,
  }) async {
    final styleFile = await _find(styleFolder, 'style.json');
    if (styleFile == null) {
      throw const FormatException('style.json not found in the style pack');
    }
    final style = jsonDecode(await styleFile.readAsString());
    if (style is! Map<String, dynamic>) {
      throw const FormatException('style.json is not an object');
    }
    final sources = style['sources'];
    final vectorSources = <String>{
      if (sources is Map)
        for (final entry in sources.entries)
          if (entry.value is Map && (entry.value as Map)['type'] == 'vector')
            '${entry.key}',
    };
    if (vectorSources.isEmpty) {
      throw const FormatException('style.json has no vector source');
    }
    // Layers of other sources (raster hill shading, …) have no provider on the phone: they are left out.
    final layers = style['layers'];
    final themeJson = <String, dynamic>{
      ...style,
      'layers': [
        if (layers is List)
          for (final layer in layers)
            if (layer is Map &&
                (layer['source'] == null ||
                    vectorSources.contains(layer['source'])))
              layer,
      ],
    };
    final databases = <Database>[];
    for (final map in maps) {
      final file = File('${root.path}/${map.fileName}');
      if (await file.exists()) {
        databases.add(
          await openDatabase(file.path, readOnly: true, singleInstance: false),
        );
      }
    }
    if (databases.isEmpty) {
      throw const FormatException('no map file on the phone');
    }
    final minZoom = maps.map((m) => m.minZoom ?? 0).reduce(math.min);
    final maxZoom = maps.map((m) => m.maxZoom ?? 14).reduce(math.max);
    final provider = MbTilesVectorTileProvider(
      databases,
      minZoom: minZoom,
      maxZoom: maxZoom,
    );
    return OfflineBaseMap._(
      theme: vtr.ThemeReader().read(themeJson),
      providers: TileProviders({for (final s in vectorSources) s: provider}),
      sprites: await _sprites(styleFolder, style['sprite']),
      attribution: {for (final m in maps) m.attribution}.join(' · '),
      minZoom: minZoom,
      maxZoom: maxZoom,
      provider: provider,
    );
  }

  /// For tests of the widgets that read [OfflineMapController.base]; never opens a file.
  @visibleForTesting
  static OfflineBaseMap empty() {
    final provider = MbTilesVectorTileProvider(const []);
    return OfflineBaseMap._(
      theme: vtr.ThemeReader().read(const {'version': 8, 'layers': []}),
      providers: TileProviders({'openmaptiles': provider}),
      sprites: null,
      attribution: MapManifest.defaultAttribution,
      minZoom: 0,
      maxZoom: 14,
      provider: provider,
    );
  }

  /// The sprite sheet named by the style's `sprite` URL (its last path segment), `@2x` first. Missing sprites only
  /// lose the icons.
  static Future<SpriteStyle?> _sprites(
    Directory folder,
    Object? spriteUrl,
  ) async {
    if (spriteUrl is! String || spriteUrl.trim().isEmpty) {
      return null;
    }
    final base = Uri.tryParse(spriteUrl)?.pathSegments.lastOrNull ?? 'sprite';
    for (final name in ['$base@2x', base]) {
      final json = await _find(folder, '$name.json');
      final png = await _find(folder, '$name.png');
      if (json == null || png == null) {
        continue;
      }
      try {
        final index = jsonDecode(await json.readAsString());
        if (index is Map<String, dynamic>) {
          return SpriteStyle(
            atlasProvider: png.readAsBytes,
            index: vtr.SpriteIndexReader().read(index),
          );
        }
      } on Object {
        continue;
      }
    }
    return null;
  }

  static Future<File?> _find(Directory folder, String name) async {
    if (!await folder.exists()) {
      return null;
    }
    await for (final entity in folder.list(recursive: true)) {
      if (entity is File && entity.uri.pathSegments.last == name) {
        return entity;
      }
    }
    return null;
  }
}
