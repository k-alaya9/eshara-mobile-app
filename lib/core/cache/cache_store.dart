import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_ce/hive.dart';

/// One cached JSON document and when it was saved.
class CachedEntry {
  const CachedEntry({required this.data, required this.savedAt});

  final Map<String, dynamic> data;
  final DateTime savedAt;
}

/// The offline cache of screens (M07 rule 1: data is stored after every successful load and shown at once on the
/// next open). Keys carry the user and company, so one account never sees another's data.
abstract interface class CacheStore {
  CachedEntry? read(String key);
  Future<void> write(String key, Map<String, dynamic> data, DateTime savedAt);
  Future<void> delete(String key);
  Future<void> clear();
}

/// [CacheStore] in a Hive box encrypted with AES-256. The key is random, made on first use and kept in the platform
/// keystore, so fleet data at rest is unreadable without it.
class HiveCacheStore implements CacheStore {
  HiveCacheStore(this._box);

  static const boxName = 'cache';
  static const _keyName = 'cache.encryption_key';

  static Future<HiveCacheStore> open({FlutterSecureStorage? secure}) async {
    final storage = secure ?? const FlutterSecureStorage();
    var encoded = await storage.read(key: _keyName);
    if (encoded == null) {
      final random = Random.secure();
      encoded = base64Encode([
        for (var i = 0; i < 32; i++) random.nextInt(256),
      ]);
      await storage.write(key: _keyName, value: encoded);
    }
    final box = await Hive.openBox<String>(
      boxName,
      encryptionCipher: HiveAesCipher(base64Decode(encoded)),
    );
    return HiveCacheStore(box);
  }

  final Box<String> _box;

  @override
  CachedEntry? read(String key) {
    final raw = _box.get(key);
    if (raw == null) {
      return null;
    }
    try {
      final json = jsonDecode(raw);
      if (json is! Map<String, dynamic>) {
        return null;
      }
      final savedAt = DateTime.tryParse(json['savedAt'] as String? ?? '');
      final data = json['data'];
      if (savedAt == null || data is! Map<String, dynamic>) {
        return null;
      }
      return CachedEntry(data: data, savedAt: savedAt);
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> write(String key, Map<String, dynamic> data, DateTime savedAt) {
    return _box.put(
      key,
      jsonEncode({'savedAt': savedAt.toUtc().toIso8601String(), 'data': data}),
    );
  }

  @override
  Future<void> delete(String key) => _box.delete(key);

  @override
  Future<void> clear() async {
    await _box.clear();
  }
}

/// [CacheStore] in memory, for tests.
class MemoryCacheStore implements CacheStore {
  final Map<String, CachedEntry> entries = {};

  @override
  CachedEntry? read(String key) => entries[key];

  @override
  Future<void> write(
    String key,
    Map<String, dynamic> data,
    DateTime savedAt,
  ) async {
    // Round-trip through JSON, like the real store, so tests catch values that cannot be cached.
    final copy = jsonDecode(jsonEncode(data)) as Map<String, dynamic>;
    entries[key] = CachedEntry(data: copy, savedAt: savedAt);
  }

  @override
  Future<void> delete(String key) async => entries.remove(key);

  @override
  Future<void> clear() async => entries.clear();
}
