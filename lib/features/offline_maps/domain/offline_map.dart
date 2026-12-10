import '../../../core/errors/app_failure.dart';
import '../../../core/network/json_reader.dart';

/// The tiles format of a published map. The app reads [mbtiles] only: the PMTiles reader for Dart needs an older
/// `latlong2` than `flutter_map` 8, so the backend publishes MBTiles for the phone (docs/QUESTIONS.md Q43).
enum MapFormat {
  mbtiles,
  pmtiles,
  unknown;

  static MapFormat fromRaw(String? raw) => switch (raw?.toUpperCase()) {
    'MBTILES' => mbtiles,
    'PMTILES' => pmtiles,
    _ => unknown,
  };

  bool get supported => this == mbtiles;
}

/// One file the app can download: a country's tiles or the shared style pack. [downloadUrl] is a path from the
/// Gateway root that pins [version] (`?version=`), so a publish in the middle of a download cannot switch files.
class MapFile {
  const MapFile({
    required this.version,
    required this.sizeBytes,
    required this.sha256,
    required this.downloadUrl,
  });

  final String version;
  final int sizeBytes;

  /// Lower-case hex SHA-256 of the whole file.
  final String sha256;
  final String downloadUrl;

  static MapFile? tryFrom(JsonMap json) {
    final version = JsonReader.string(json, 'version');
    final size = JsonReader.integer(json, 'sizeBytes');
    final sha = JsonReader.string(json, 'sha256')?.toLowerCase();
    final url = JsonReader.string(json, 'downloadUrl');
    if (version == null ||
        size == null ||
        size <= 0 ||
        sha == null ||
        !RegExp(r'^[0-9a-f]{64}$').hasMatch(sha) ||
        url == null ||
        !url.startsWith('/')) {
      return null;
    }
    return MapFile(
      version: version,
      sizeBytes: size,
      sha256: sha,
      downloadUrl: url,
    );
  }

  JsonMap toJson() => {
    'version': version,
    'sizeBytes': sizeBytes,
    'sha256': sha256,
    'downloadUrl': downloadUrl,
  };
}

/// A row of `GET /maps/countries`: a country with a published map.
class MapCountry {
  const MapCountry({
    required this.code,
    required this.nameAr,
    required this.nameEn,
    required this.version,
    required this.format,
    required this.sizeBytes,
  });

  final String code;
  final String nameAr;
  final String nameEn;
  final String version;
  final MapFormat format;
  final int sizeBytes;

  String name(String languageCode) => languageCode == 'en' ? nameEn : nameAr;

  static MapCountry? tryFrom(JsonMap json) {
    final code = JsonReader.string(json, 'countryCode')?.toUpperCase();
    final version = JsonReader.string(json, 'version');
    if (code == null || code.length != 2 || version == null) {
      return null;
    }
    return MapCountry(
      code: code,
      nameAr: JsonReader.string(json, 'nameAr') ?? code,
      nameEn: JsonReader.string(json, 'nameEn') ?? code,
      version: version,
      format: MapFormat.fromRaw(JsonReader.string(json, 'format')),
      sizeBytes: JsonReader.integer(json, 'sizeBytes') ?? 0,
    );
  }
}

/// `GET /maps/{country}/manifest`: the published map of one country and the style pack every country shares.
class MapManifest {
  const MapManifest({
    required this.country,
    required this.format,
    required this.tiles,
    required this.style,
    this.minZoom,
    this.maxZoom,
    this.bounds,
    this.osmDataDate,
    this.attribution = defaultAttribution,
  });

  static const defaultAttribution = '© OpenStreetMap contributors';

  final MapCountry country;
  final MapFormat format;
  final MapFile tiles;

  /// Null until a style pack is published.
  final MapFile? style;
  final int? minZoom;
  final int? maxZoom;

  /// `[minLon, minLat, maxLon, maxLat]`.
  final List<double>? bounds;

  /// `yyyy-MM-dd` of the OpenStreetMap data.
  final String? osmDataDate;

  /// Must stay on the map (OpenStreetMap licence).
  final String attribution;

  static MapManifest parse(Object? body) {
    final json = JsonReader.asObject(body, context: 'map manifest');
    final country = MapCountry.tryFrom(json);
    final tiles = MapFile.tryFrom(json);
    if (country == null || tiles == null) {
      throw AppFailure.malformed('map manifest');
    }
    final styleJson = JsonReader.optionalObject(json, 'style');
    return MapManifest(
      country: country,
      format: MapFormat.fromRaw(JsonReader.string(json, 'format')),
      tiles: tiles,
      style: styleJson == null ? null : MapFile.tryFrom(styleJson),
      minZoom: JsonReader.integer(json, 'minZoom'),
      maxZoom: JsonReader.integer(json, 'maxZoom'),
      bounds: _bounds(json['bounds']),
      osmDataDate: JsonReader.string(json, 'osmDataDate'),
      attribution: JsonReader.string(json, 'attribution') ?? defaultAttribution,
    );
  }

  static List<double>? _bounds(Object? raw) {
    if (raw is! List || raw.length != 4 || raw.any((v) => v is! num)) {
      return null;
    }
    return [for (final v in raw) (v as num).toDouble()];
  }
}

/// A country map stored on the phone, verified against its SHA-256.
class InstalledMap {
  const InstalledMap({
    required this.code,
    required this.nameAr,
    required this.nameEn,
    required this.version,
    required this.sha256,
    required this.sizeBytes,
    required this.fileName,
    this.minZoom,
    this.maxZoom,
    this.osmDataDate,
    this.attribution = MapManifest.defaultAttribution,
  });

  final String code;
  final String nameAr;
  final String nameEn;
  final String version;
  final String sha256;
  final int sizeBytes;

  /// Inside the maps folder.
  final String fileName;
  final int? minZoom;
  final int? maxZoom;
  final String? osmDataDate;
  final String attribution;

  String name(String languageCode) => languageCode == 'en' ? nameEn : nameAr;

  factory InstalledMap.of(MapManifest manifest, String fileName) =>
      InstalledMap(
        code: manifest.country.code,
        nameAr: manifest.country.nameAr,
        nameEn: manifest.country.nameEn,
        version: manifest.tiles.version,
        sha256: manifest.tiles.sha256,
        sizeBytes: manifest.tiles.sizeBytes,
        fileName: fileName,
        minZoom: manifest.minZoom,
        maxZoom: manifest.maxZoom,
        osmDataDate: manifest.osmDataDate,
        attribution: manifest.attribution,
      );

  static InstalledMap? tryFrom(Object? raw) {
    if (raw is! Map) {
      return null;
    }
    final json = raw.cast<String, Object?>();
    final code = JsonReader.string(json, 'code');
    final version = JsonReader.string(json, 'version');
    final sha = JsonReader.string(json, 'sha256');
    final file = JsonReader.string(json, 'fileName');
    if (code == null || version == null || sha == null || file == null) {
      return null;
    }
    return InstalledMap(
      code: code,
      nameAr: JsonReader.string(json, 'nameAr') ?? code,
      nameEn: JsonReader.string(json, 'nameEn') ?? code,
      version: version,
      sha256: sha,
      sizeBytes: JsonReader.integer(json, 'sizeBytes') ?? 0,
      fileName: file,
      minZoom: JsonReader.integer(json, 'minZoom'),
      maxZoom: JsonReader.integer(json, 'maxZoom'),
      osmDataDate: JsonReader.string(json, 'osmDataDate'),
      attribution:
          JsonReader.string(json, 'attribution') ??
          MapManifest.defaultAttribution,
    );
  }

  JsonMap toJson() => {
    'code': code,
    'nameAr': nameAr,
    'nameEn': nameEn,
    'version': version,
    'sha256': sha256,
    'sizeBytes': sizeBytes,
    'fileName': fileName,
    'minZoom': minZoom,
    'maxZoom': maxZoom,
    'osmDataDate': osmDataDate,
    'attribution': attribution,
  };
}

/// The style pack stored on the phone, unzipped into [folderName].
class InstalledStyle {
  const InstalledStyle({
    required this.version,
    required this.sha256,
    required this.folderName,
  });

  final String version;
  final String sha256;
  final String folderName;

  static InstalledStyle? tryFrom(Object? raw) {
    if (raw is! Map) {
      return null;
    }
    final json = raw.cast<String, Object?>();
    final version = JsonReader.string(json, 'version');
    final sha = JsonReader.string(json, 'sha256');
    final folder = JsonReader.string(json, 'folderName');
    if (version == null || sha == null || folder == null) {
      return null;
    }
    return InstalledStyle(version: version, sha256: sha, folderName: folder);
  }

  JsonMap toJson() => {
    'version': version,
    'sha256': sha256,
    'folderName': folderName,
  };
}
