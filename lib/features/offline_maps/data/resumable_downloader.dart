import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart' as crypto;
import 'package:dio/dio.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/failure_mapper.dart';
import '../domain/offline_map.dart';

/// Why a map download stopped.
enum MapDownloadError {
  /// `404 MAP-004`: the pinned version can no longer be downloaded (two publishes since). Read the manifest again.
  versionGone,

  /// The finished file does not match the manifest's SHA-256. The partial file was deleted.
  checksumMismatch,

  /// The phone ran out of space while writing.
  noSpace,

  /// Network, server or permission failure: see [MapDownloadException.failure].
  failure,
}

class MapDownloadException implements Exception {
  const MapDownloadException(this.error, [this.failure]);

  final MapDownloadError error;
  final AppFailure? failure;

  @override
  String toString() => 'MapDownloadException(${error.name}, $failure)';
}

/// Downloads one map file the way the maps guide asks («Downloading safely»):
///
/// 1. the URL pins the version (`?version=`);
/// 2. bytes go to `<target>.part`, never over the file in use;
/// 3. after any cut the same `.part` resumes with `Range: bytes=<size>-` and `If-Range: "<sha256>"`; a 200 means the
///    file changed (the `.part` is truncated), a 416 means the `.part` is already complete or broken;
/// 4. the whole `.part` is checked against the manifest's SHA-256;
/// 5. only then it is renamed to [target]. A mismatch deletes it.
///
/// One range per request, a 60 s read timeout (no data), and the shared [Dio] so the access token is refreshed before
/// each new request.
class ResumableDownloader {
  ResumableDownloader(
    Dio dio, {
    this.readTimeout = const Duration(seconds: 60),
    Future<String> Function(String path)? hashOf,
  }) : _dioOf = (() => dio),
       _hashOf = hashOf ?? sha256OfFile;

  /// The HTTP stack is resolved on the first download, so an app with no API configured still starts.
  ResumableDownloader.lazy(
    Dio Function() dio, {
    this.readTimeout = const Duration(seconds: 60),
  }) : _dioOf = dio,
       _hashOf = sha256OfFile;

  final Dio Function() _dioOf;
  Dio get _dio => _dioOf();
  final Duration readTimeout;
  final Future<String> Function(String path) _hashOf;

  static File partOf(File target) => File('${target.path}.part');

  /// Downloads [file] into [target]. [onProgress] gets the bytes on disk and the total.
  Future<void> download(
    MapFile file,
    File target, {
    void Function(int received, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final part = partOf(target);
    await part.parent.create(recursive: true);
    var restarted = false;
    while (true) {
      var offset = await part.exists() ? await part.length() : 0;
      if (offset > file.sizeBytes) {
        await _delete(part);
        offset = 0;
      }
      onProgress?.call(offset, file.sizeBytes);
      if (offset == file.sizeBytes) {
        break; // Already complete: check it.
      }
      final status = await _fetch(
        file,
        part,
        offset,
        onProgress: onProgress,
        cancelToken: cancelToken,
      );
      if (status == 416) {
        final size = await part.exists() ? await part.length() : 0;
        if (size == file.sizeBytes) {
          break;
        }
        await _delete(part);
        if (restarted) {
          throw const MapDownloadException(MapDownloadError.failure);
        }
        restarted = true;
        continue;
      }
      break;
    }
    final hash = await _hashOf(part.path);
    if (hash.toLowerCase() != file.sha256) {
      await _delete(part);
      throw const MapDownloadException(MapDownloadError.checksumMismatch);
    }
    if (await target.exists()) {
      await target.delete();
    }
    await part.rename(target.path);
  }

  /// One request from [offset]. Returns the HTTP status (200, 206 or 416).
  Future<int> _fetch(
    MapFile file,
    File part,
    int offset, {
    void Function(int received, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final Response<ResponseBody> response;
    try {
      response = await _dio.get<ResponseBody>(
        file.downloadUrl,
        cancelToken: cancelToken,
        options: Options(
          responseType: ResponseType.stream,
          receiveTimeout: readTimeout,
          headers: {
            'Accept': '*/*',
            if (offset > 0) 'Range': 'bytes=$offset-',
            if (offset > 0) 'If-Range': '"${file.sha256}"',
          },
          validateStatus: (s) => s == 200 || s == 206 || s == 416,
        ),
      );
    } on DioException catch (error) {
      throw await _failureOf(error, part);
    }
    final status = response.statusCode ?? 0;
    final body = response.data;
    if (status == 416 || body == null) {
      await body?.stream.drain<void>().catchError((Object _) {});
      return 416;
    }
    var start = 0;
    if (status == 206) {
      final range = response.headers.value('content-range');
      final match = RegExp(r'bytes\s+(\d+)-').firstMatch(range ?? '');
      start = int.tryParse(match?.group(1) ?? '') ?? -1;
      if (start != offset) {
        // Not the rest of our file: start again from byte 0.
        await body.stream.drain<void>().catchError((Object _) {});
        await _delete(part);
        return 416;
      }
    }
    final sink = part.openWrite(
      mode: status == 206 ? FileMode.append : FileMode.write,
    );
    var received = start;
    var lastReport = DateTime.fromMillisecondsSinceEpoch(0);
    try {
      await for (final chunk in body.stream) {
        sink.add(chunk);
        received += chunk.length;
        final now = DateTime.now();
        if (now.difference(lastReport) > const Duration(milliseconds: 250)) {
          lastReport = now;
          onProgress?.call(received, file.sizeBytes);
        }
      }
      await sink.flush();
    } on FileSystemException catch (error) {
      await _closeQuietly(sink);
      throw _fileFailure(error);
    } on DioException catch (error) {
      await _closeQuietly(sink);
      throw MapDownloadException(
        MapDownloadError.failure,
        FailureMapper.fromDio(error),
      );
    } on Object {
      await _closeQuietly(sink);
      throw const MapDownloadException(
        MapDownloadError.failure,
        AppFailure(kind: FailureKind.network, message: 'The download was cut.'),
      );
    }
    try {
      await sink.close();
    } on FileSystemException catch (error) {
      throw _fileFailure(error);
    }
    onProgress?.call(received, file.sizeBytes);
    return status;
  }

  /// A failed request. The body of an error is a stream here, so its `ErrorCode` is read by hand.
  static Future<MapDownloadException> _failureOf(
    DioException error,
    File part,
  ) async {
    final response = error.response;
    String? code;
    final data = response?.data;
    if (data is ResponseBody) {
      try {
        final text = await utf8.decodeStream(data.stream);
        code = FailureMapper.errorCodeOf(jsonDecode(text));
      } on Object {
        code = null;
      }
    }
    if (response?.statusCode == 404 && code == 'MAP-004') {
      await _delete(part);
      return const MapDownloadException(MapDownloadError.versionGone);
    }
    final mapped = FailureMapper.fromDio(error);
    return MapDownloadException(
      MapDownloadError.failure,
      code == null || mapped.code != null
          ? mapped
          : AppFailure(
              kind: mapped.kind,
              message: mapped.message,
              statusCode: mapped.statusCode,
              code: code,
              requestId: mapped.requestId,
              uncertain: mapped.uncertain,
            ),
    );
  }

  static MapDownloadException _fileFailure(FileSystemException error) {
    // ENOSPC is 28 on Linux, Android and Apple platforms; 112 is Windows' «disk full».
    final code = error.osError?.errorCode;
    if (code == 28 || code == 112) {
      return const MapDownloadException(MapDownloadError.noSpace);
    }
    return const MapDownloadException(
      MapDownloadError.failure,
      AppFailure(
        kind: FailureKind.unknown,
        message: 'The map could not be written to the phone.',
      ),
    );
  }

  static Future<void> _closeQuietly(IOSink sink) async {
    try {
      await sink.close();
    } on Object {
      // The original error is the one that matters.
    }
  }

  static Future<void> _delete(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } on FileSystemException {
      // Nothing to clean up.
    }
  }
}

/// SHA-256 of a file, read in a background isolate (maps are hundreds of MB).
Future<String> sha256OfFile(String path) => Isolate.run(() async {
  final digest = await crypto.sha256.bind(File(path).openRead()).first;
  return digest.toString();
});
