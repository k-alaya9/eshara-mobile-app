import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart' as crypto;
import 'package:dio/dio.dart';
import 'package:fleet_platform_mobile/core/network/api_client.dart';
import 'package:fleet_platform_mobile/core/network/dio_factory.dart';
import 'package:fleet_platform_mobile/core/session/session_events.dart';
import 'package:fleet_platform_mobile/core/storage/token_storage.dart';
import 'package:fleet_platform_mobile/features/offline_maps/data/map_remote_data_source.dart';
import 'package:fleet_platform_mobile/features/offline_maps/data/offline_base_map.dart';
import 'package:fleet_platform_mobile/features/offline_maps/data/offline_map_store.dart';
import 'package:fleet_platform_mobile/features/offline_maps/data/resumable_downloader.dart';
import 'package:fleet_platform_mobile/features/offline_maps/domain/offline_map.dart';
import 'package:fleet_platform_mobile/features/offline_maps/presentation/offline_map_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_http_adapter.dart';

Dio _dio(FakeHttpAdapter adapter) => ApiNetwork(
  baseUri: Uri.parse('https://gw.test'),
  tokens: InMemoryTokenStorage(
    const AuthTokens(accessToken: 'token', refreshToken: 'refresh'),
  ),
  sessionEvents: SessionEvents(),
  adapter: adapter,
).dio;

String _sha(List<int> bytes) => crypto.sha256.convert(bytes).toString();

ResponseBody _bytes(
  int status,
  List<int> bytes, {
  Map<String, List<String>> headers = const {},
}) => ResponseBody(
  Stream.value(Uint8List.fromList(bytes)),
  status,
  headers: headers,
);

MapFile _file(List<int> bytes, {String version = '2026.11.15-1'}) => MapFile(
  version: version,
  sizeBytes: bytes.length,
  sha256: _sha(bytes),
  downloadUrl: '/map-service/api/v1/maps/SY/download?version=$version',
);

void main() {
  late Directory temp;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('maps_test');
  });

  tearDown(() async {
    if (await temp.exists()) {
      await temp.delete(recursive: true);
    }
  });

  group('MapManifest', () {
    test('reads the guide example', () {
      final manifest = MapManifest.parse({
        'countryCode': 'SY',
        'nameAr': 'سوريا',
        'nameEn': 'Syria',
        'version': '2026.11.15-1',
        'format': 'MBTILES',
        'sizeBytes': 734003200,
        'sha256': 'A' * 64,
        'downloadUrl':
            '/map-service/api/v1/maps/SY/download?version=2026.11.15-1',
        'minZoom': 0,
        'maxZoom': 14,
        'bounds': [35.7, 32.3, 42.4, 37.3],
        'osmDataDate': '2026-11-10',
        'attribution': '© OpenStreetMap contributors',
        'style': {
          'version': '2026.11.15-1',
          'sizeBytes': 5242880,
          'sha256': 'b' * 64,
          'downloadUrl':
              '/map-service/api/v1/maps/style/download?version=2026.11.15-1',
        },
      });
      expect(manifest.country.code, 'SY');
      expect(manifest.format, MapFormat.mbtiles);
      expect(manifest.tiles.sha256, 'a' * 64, reason: 'lower-cased');
      expect(manifest.bounds, [35.7, 32.3, 42.4, 37.3]);
      expect(manifest.style?.sizeBytes, 5242880);
    });

    test('PMTiles is read but not supported; a missing style is null', () {
      final manifest = MapManifest.parse({
        'countryCode': 'sy',
        'version': '1',
        'format': 'PMTILES',
        'sizeBytes': 10,
        'sha256': 'c' * 64,
        'downloadUrl': '/x',
        'style': null,
      });
      expect(manifest.country.code, 'SY');
      expect(manifest.format.supported, isFalse);
      expect(manifest.style, isNull);
    });
  });

  group('ResumableDownloader', () {
    final content = utf8.encode('the whole map file, 40 bytes long......');

    test('a fresh download is verified and renamed', () async {
      final adapter = FakeHttpAdapter((options, _) => _bytes(200, content));
      final target = File('${temp.path}/SY.mbtiles');
      await ResumableDownloader(_dio(adapter)).download(_file(content), target);
      expect(await target.readAsBytes(), content);
      expect(await ResumableDownloader.partOf(target).exists(), isFalse);
      final request = adapter.requests.single;
      expect(request.uri.queryParameters['version'], '2026.11.15-1');
      expect(request.headers['Range'], isNull);
    });

    test('a cut download resumes with Range and If-Range', () async {
      final target = File('${temp.path}/SY.mbtiles');
      await ResumableDownloader.partOf(target)
          .writeAsBytes(content.sublist(0, 10));
      final adapter = FakeHttpAdapter(
        (options, _) => _bytes(
          206,
          content.sublist(10),
          headers: {
            'content-range': [
              'bytes 10-${content.length - 1}/${content.length}',
            ],
          },
        ),
      );
      final file = _file(content);
      await ResumableDownloader(_dio(adapter)).download(file, target);
      final request = adapter.requests.single;
      expect(request.headers['Range'], 'bytes=10-');
      expect(request.headers['If-Range'], '"${file.sha256}"');
      expect(await target.readAsBytes(), content);
    });

    test(
      'a 200 to a resume means the file changed: the part starts over',
      () async {
        final target = File('${temp.path}/SY.mbtiles');
        await ResumableDownloader.partOf(target)
            .writeAsBytes(utf8.encode('stale'));
        final adapter = FakeHttpAdapter((options, _) => _bytes(200, content));
        await ResumableDownloader(_dio(adapter))
            .download(_file(content), target);
        expect(await target.readAsBytes(), content);
      },
    );

    test('a complete part is only checked, not downloaded again', () async {
      final target = File('${temp.path}/SY.mbtiles');
      await ResumableDownloader.partOf(target).writeAsBytes(content);
      final adapter = FakeHttpAdapter((options, _) => _bytes(416, const []));
      await ResumableDownloader(_dio(adapter)).download(_file(content), target);
      expect(adapter.requests, isEmpty);
      expect(await target.readAsBytes(), content);
    });

    test(
      'a checksum mismatch deletes the part and keeps the old map',
      () async {
        final target = File('${temp.path}/SY.mbtiles');
        await target.writeAsString('the map in use');
        final adapter = FakeHttpAdapter(
          (options, _) => _bytes(200, utf8.encode('x' * content.length)),
        );
        await expectLater(
          ResumableDownloader(_dio(adapter)).download(_file(content), target),
          throwsA(
            isA<MapDownloadException>().having(
              (e) => e.error,
              'error',
              MapDownloadError.checksumMismatch,
            ),
          ),
        );
        expect(await ResumableDownloader.partOf(target).exists(), isFalse);
        expect(await target.readAsString(), 'the map in use');
      },
    );

    test('404 MAP-004: the version is gone and the part is deleted', () async {
      final target = File('${temp.path}/SY.mbtiles');
      await ResumableDownloader.partOf(target).writeAsBytes([1, 2, 3]);
      final adapter = FakeHttpAdapter(
        (options, _) =>
            jsonResponse(404, {'ErrorCode': 'MAP-004', 'Message': 'gone'}),
      );
      await expectLater(
        ResumableDownloader(_dio(adapter)).download(_file(content), target),
        throwsA(
          isA<MapDownloadException>().having(
            (e) => e.error,
            'error',
            MapDownloadError.versionGone,
          ),
        ),
      );
      expect(await ResumableDownloader.partOf(target).exists(), isFalse);
    });
  });

  group('OfflineMapController', () {
    final tiles = utf8.encode('fake mbtiles bytes');
    final styleZip = ZipEncoder().encode(
      Archive()..addFile(
        ArchiveFile.bytes(
          'style.json',
          utf8.encode('{"version":8,"sources":{},"layers":[]}'),
        ),
      ),
    );

    Map<String, Object?> manifest({
      String version = '2026.11.15-1',
      String format = 'MBTILES',
    }) => {
      'countryCode': 'SY',
      'nameAr': 'سوريا',
      'nameEn': 'Syria',
      'version': version,
      'format': format,
      'sizeBytes': tiles.length,
      'sha256': _sha(tiles),
      'downloadUrl': '/map-service/api/v1/maps/SY/download?version=$version',
      'minZoom': 0,
      'maxZoom': 14,
      'style': {
        'version': 's1',
        'sizeBytes': styleZip.length,
        'sha256': _sha(styleZip),
        'downloadUrl': '/map-service/api/v1/maps/style/download?version=s1',
      },
    };

    late Map<String, Object?> published;
    late FakeHttpAdapter adapter;
    var wifi = true;
    var now = DateTime.utc(2026, 11, 17, 9);

    OfflineMapController build() {
      adapter = FakeHttpAdapter((options, _) {
        final path = options.uri.path;
        if (path.endsWith('/countries')) {
          return jsonResponse(200, [published]);
        }
        if (path.endsWith('/manifest')) {
          return jsonResponse(200, published);
        }
        if (path.endsWith('/style/download')) {
          return _bytes(200, styleZip);
        }
        return _bytes(200, tiles);
      });
      final dio = _dio(adapter);
      return OfflineMapController(
        remote: MapRemoteDataSource(ApiClient(dio)),
        downloader: ResumableDownloader(dio),
        store: () async => OfflineMapStore(temp),
        onWifi: () async => wifi,
        online: () async => true,
        openBase: (_, _) async => OfflineBaseMap.empty(),
        clock: () => now,
      )..onInit();
    }

    Future<void> idle(OfflineMapController maps) async {
      while (maps.task.value != null) {
        await maps.task.stream.firstWhere((t) => t == null);
      }
    }

    setUp(() {
      published = manifest();
      wifi = true;
      now = DateTime.utc(2026, 11, 17, 9);
    });

    test('downloads the style pack, then the country, then shows it', () async {
      final maps = build();
      expect(await maps.download('SY'), MapStartResult.started);
      await idle(maps);
      expect(maps.errors, isEmpty);
      expect(maps.index.value.countries['SY']?.version, '2026.11.15-1');
      expect(maps.index.value.style?.version, 's1');
      expect(maps.base.value, isNotNull);
      expect(await File('${temp.path}/style-s1/style.json').exists(), isTrue);
      expect(
        await File('${temp.path}/SY-2026.11.15-1.mbtiles').exists(),
        isTrue,
      );
      final reloaded = await OfflineMapStore(temp).load();
      expect(reloaded.countries.keys, ['SY'], reason: 'kept across restarts');
    });

    test('Wi-Fi only: mobile data needs the user to agree', () async {
      wifi = false;
      final maps = build();
      await maps.ready();
      expect(await maps.download('SY'), MapStartResult.needsWifi);
      expect(adapter.requests, isEmpty);
      expect(
        await maps.download('SY', overrideWifi: true),
        MapStartResult.started,
      );
      await idle(maps);
      expect(maps.hasMap, isTrue);
    });

    test('a PMTiles map is not downloaded', () async {
      published = manifest(format: 'PMTILES');
      final maps = build();
      await maps.download('SY');
      await idle(maps);
      expect(maps.errors['SY'], MapTaskError.unsupportedFormat);
      expect(maps.hasMap, isFalse);
      expect(adapter.requestsTo('/download'), isEmpty);
    });

    test(
      'a new version is fetched at the daily check, the old file goes',
      () async {
        final maps = build();
        await maps.download('SY');
        await idle(maps);
        published = manifest(version: '2026.11.20-1');
        now = now.add(const Duration(hours: 25));
        await maps.checkForUpdates();
        await idle(maps);
        expect(maps.index.value.countries['SY']?.version, '2026.11.20-1');
        expect(
          await File('${temp.path}/SY-2026.11.15-1.mbtiles').exists(),
          isFalse,
        );
      },
    );

    test('off Wi-Fi the update is only offered', () async {
      final maps = build();
      await maps.download('SY');
      await idle(maps);
      published = manifest(version: '2026.11.20-1');
      wifi = false;
      await maps.checkForUpdates(force: true);
      await idle(maps);
      expect(maps.index.value.countries['SY']?.version, '2026.11.15-1');
      expect(maps.updateAvailable('SY'), isTrue);
    });

    test('the check runs at most once a day', () async {
      final maps = build();
      await maps.download('SY');
      await idle(maps);
      await maps.checkForUpdates(force: true);
      final before = adapter.requestsTo('/manifest').length;
      now = now.add(const Duration(hours: 2));
      await maps.checkForUpdates();
      expect(adapter.requestsTo('/manifest').length, before);
    });

    test('deleting the last country removes the map and the style', () async {
      final maps = build();
      await maps.download('SY');
      await idle(maps);
      await maps.delete('SY');
      expect(maps.hasMap, isFalse);
      expect(maps.base.value, isNull);
      expect(maps.index.value.style, isNull);
      expect(
        await File('${temp.path}/SY-2026.11.15-1.mbtiles').exists(),
        isFalse,
      );
    });
  });
}
