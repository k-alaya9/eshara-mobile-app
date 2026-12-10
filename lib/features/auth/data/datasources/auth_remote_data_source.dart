import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/interceptors/auth_interceptor.dart';
import '../../../../core/network/json_reader.dart';
import '../models/auth_models.dart';

/// HTTP calls of the authentication service. Returns DTOs only; no domain logic here.
class AuthRemoteDataSource {
  const AuthRemoteDataSource(this._api);

  final ApiClient _api;

  static const _public = {AuthInterceptor.skipAuthKey: true};

  /// Without a code: `verificationRequired` with `method` `EMAIL` (a code is e-mailed; calling again sends a new one),
  /// `TOTP_SETUP` or `TOTP`, or the tokens. With [verificationCode] (the e-mailed or the app's code) or
  /// [recoveryCode]: the next step or the tokens. The password is checked on every call (401 `AUTH-001`).
  ///
  /// E-mail code errors: 400 `AUTH-021`, 429 `AUTH-022`, 403 `AUTH-023`. Authenticator errors: 400 `AUTH-028`
  /// (`attemptsLeft`), 429 `AUTH-029` (`unlockAt`), 400 `AUTH-030` (no pending link), 500 `AUTH-033`.
  Future<LoginAnswerDto> login({
    required String loginType,
    required String loginValue,
    required String password,
    String? verificationCode,
    String? recoveryCode,
    Map<String, String>? device,
  }) async {
    final body = await _api.post(
      ApiEndpoints.login,
      body: {
        'loginType': loginType,
        'loginValue': loginValue,
        'password': password,
        'verificationCode': ?verificationCode,
        'recoveryCode': ?recoveryCode,
        // Every call: the session opens on the last one. Servers that do not know it ignore it.
        if (device != null && device.isNotEmpty) 'device': device,
      },
      extra: _public,
    );
    return LoginAnswerDto.fromJson(body);
  }

  /// `GET /auth/mfa`: the signed-in user's authenticator state.
  Future<MfaStatusDto> mfaStatus() async =>
      MfaStatusDto.fromJson(await _api.get(ApiEndpoints.mfa));

  /// Starts a link (or a new phone). [totpCode] or [recoveryCode] only when an app is already on. 422 `AUTH-024` /
  /// 423 `AUTH-025` for the password.
  Future<TotpSetupDto> startTotpSetup({
    required String password,
    String? totpCode,
    String? recoveryCode,
  }) async {
    final body = await _api.post(
      ApiEndpoints.mfaTotpSetup,
      body: {
        'password': password,
        'totpCode': ?totpCode,
        'recoveryCode': ?recoveryCode,
      },
    );
    return TotpSetupDto.fromJson(body);
  }

  /// The new app's first code. Answers the ten recovery codes, once.
  Future<List<String>> confirmTotpSetup(String totpCode) async {
    final body = await _api.post(
      ApiEndpoints.mfaTotpConfirm,
      body: {'totpCode': totpCode},
    );
    return recoveryCodesOf(
      JsonReader.asObject(body, context: 'authenticator confirm'),
    );
  }

  /// 204. 403 `AUTH-032` for a role that needs the app.
  Future<void> disableTotp({
    required String password,
    String? totpCode,
    String? recoveryCode,
  }) {
    return _api.post(
      ApiEndpoints.mfaTotpDisable,
      body: {
        'password': password,
        'totpCode': ?totpCode,
        'recoveryCode': ?recoveryCode,
      },
    );
  }

  /// Ten new recovery codes; the old ones stop working. 409 `AUTH-031` when no app is on.
  Future<List<String>> regenerateRecoveryCodes({
    String? totpCode,
    String? recoveryCode,
  }) async {
    final body = await _api.post(
      ApiEndpoints.mfaRecoveryCodes,
      body: {'totpCode': ?totpCode, 'recoveryCode': ?recoveryCode},
    );
    return recoveryCodesOf(
      JsonReader.asObject(body, context: 'recovery codes'),
    );
  }

  Future<void> logout() => _api.post(ApiEndpoints.logout);

  Future<PermissionsDto> myPermissions() async {
    return PermissionsDto.fromJson(await _api.get(ApiEndpoints.myPermissions));
  }

  /// `users/{id}/roles` → `assignments` (the fallback when `me/permissions` lists no roles).
  Future<List<String>> userRoles(String userId) async {
    final json = JsonReader.asObject(
      await _api.get(ApiEndpoints.userRoles(userId)),
      context: 'user roles',
    );
    final assignments = JsonReader.asList(
      json['assignments'] ?? const [],
      context: 'user roles',
    );
    return roleCodes([
      for (final item in assignments)
        if (item is JsonMap) item['role'] ?? item,
    ]);
  }

  /// `null` when the account has no profile yet.
  Future<ProfileDto?> profile() async =>
      ProfileDto.fromJson(await _api.get(ApiEndpoints.profiles));

  Future<void> completeProfile({
    required String firstName,
    required String lastName,
    String? phone,
  }) {
    return _api.post(
      ApiEndpoints.profiles,
      body: {
        'profileData': {
          'firstName': firstName,
          'lastName': lastName,
          'phone': ?phone,
        },
      },
    );
  }

  Future<void> updateProfile({
    required String firstName,
    required String lastName,
    String? phone,
  }) {
    return _api.put(
      ApiEndpoints.profiles,
      body: {'firstName': firstName, 'lastName': lastName, 'phone': ?phone},
    );
  }

  /// 204: the account becomes `ACTIVE`; the current tokens stay valid.
  Future<void> activate(String code) =>
      _api.post(ApiEndpoints.activate, body: {'activateCode': code});

  /// Needs the session's token (INTEGRATION_CONTRACT §3.3).
  Future<void> resendActivation() => _api.post(ApiEndpoints.activationResend);

  Future<void> forgotPassword(String loginValue) {
    return _api.post(
      ApiEndpoints.passwordForgot,
      body: {'loginValue': loginValue},
      extra: _public,
    );
  }

  Future<void> resetPassword({
    required String loginValue,
    required String resetCode,
    required String newPassword,
  }) {
    return _api.post(
      ApiEndpoints.passwordReset,
      body: {
        'loginValue': loginValue,
        'resetCode': resetCode,
        'newPassword': newPassword,
      },
      extra: _public,
    );
  }

  Future<TokenPairDto> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final body = await _api.post(
      ApiEndpoints.passwordChange,
      body: {'currentPassword': currentPassword, 'newPassword': newPassword},
    );
    return TokenPairDto.fromJson(body);
  }
}
