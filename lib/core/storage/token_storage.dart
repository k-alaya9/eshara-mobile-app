import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config/app_config.dart';

/// The session's tokens. They are never logged and never written to plain preferences.
class AuthTokens {
  const AuthTokens({
    required this.accessToken,
    this.refreshToken,
    this.renewAfter,
  });

  /// Tokens from a login or refresh answer. [expiresIn] is the access token's lifetime in seconds; the token is
  /// renewed once [AppConfig.tokenRenewShare] of it has passed.
  factory AuthTokens.issued({
    required String accessToken,
    String? refreshToken,
    int? expiresIn,
    required DateTime now,
  }) {
    final renewAfter = expiresIn == null || expiresIn <= 0
        ? null
        : now.add(
            Duration(
              milliseconds: (expiresIn * 1000 * AppConfig.tokenRenewShare)
                  .round(),
            ),
          );
    return AuthTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
      renewAfter: renewAfter?.toUtc(),
    );
  }

  final String accessToken;
  final String? refreshToken;

  /// When the access token should be renewed before it is used again. Null when the server did not say how long it
  /// lives; then it is renewed only after a 401.
  final DateTime? renewAfter;

  bool shouldRenew(DateTime now) {
    final at = renewAfter;
    return at != null && !now.toUtc().isBefore(at);
  }

  /// Deliberately hides the values: this object may end up in a debugger or a crash report.
  @override
  String toString() => 'AuthTokens(<redacted>)';
}

/// Where the session's tokens live between launches.
abstract interface class TokenStorage {
  Future<AuthTokens?> read();
  Future<void> save(AuthTokens tokens);
  Future<void> clear();

  /// "Remember me". When false the tokens are kept in memory only, so the session ends when the app is closed. Any
  /// tokens already in the keystore are removed. Applies to the next [save] and every one after it.
  Future<void> setPersistent(bool persistent);
}

/// Tokens in the platform keystore/keychain (`flutter_secure_storage`). The value is cached after the first read,
/// so requests do not wait on the keystore.
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _accessKey = 'auth.access_token';
  static const _refreshKey = 'auth.refresh_token';
  static const _renewKey = 'auth.renew_after';

  final FlutterSecureStorage _storage;
  AuthTokens? _cache;
  bool _loaded = false;
  bool _persistent = true;

  @override
  Future<AuthTokens?> read() async {
    if (_loaded) {
      return _cache;
    }
    final access = await _storage.read(key: _accessKey);
    final refresh = await _storage.read(key: _refreshKey);
    final renew = await _storage.read(key: _renewKey);
    _loaded = true;
    _cache = access == null || access.isEmpty
        ? null
        : AuthTokens(
            accessToken: access,
            refreshToken: refresh,
            renewAfter: renew == null ? null : DateTime.tryParse(renew),
          );
    return _cache;
  }

  @override
  Future<void> save(AuthTokens tokens) async {
    _cache = tokens;
    _loaded = true;
    if (!_persistent) {
      await _deleteStored();
      return;
    }
    await _storage.write(key: _accessKey, value: tokens.accessToken);
    await _writeOrDelete(_refreshKey, tokens.refreshToken);
    await _writeOrDelete(_renewKey, tokens.renewAfter?.toIso8601String());
  }

  @override
  Future<void> clear() async {
    _cache = null;
    _loaded = true;
    await _deleteStored();
  }

  @override
  Future<void> setPersistent(bool persistent) async {
    _persistent = persistent;
    if (!persistent) {
      await _deleteStored();
    }
  }

  Future<void> _writeOrDelete(String key, String? value) {
    return value == null
        ? _storage.delete(key: key)
        : _storage.write(key: key, value: value);
  }

  Future<void> _deleteStored() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
    await _storage.delete(key: _renewKey);
  }
}

/// Keeps tokens in memory only. Used by tests and by any caller that must not persist the session.
class InMemoryTokenStorage implements TokenStorage {
  InMemoryTokenStorage([this._tokens]);

  AuthTokens? _tokens;
  bool persistent = true;

  @override
  Future<AuthTokens?> read() async => _tokens;

  @override
  Future<void> save(AuthTokens tokens) async => _tokens = tokens;

  @override
  Future<void> clear() async => _tokens = null;

  @override
  Future<void> setPersistent(bool persistent) async =>
      this.persistent = persistent;
}
