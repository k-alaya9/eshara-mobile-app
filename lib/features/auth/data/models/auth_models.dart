import '../../../../core/network/json_reader.dart';
import '../../../../core/errors/app_failure.dart';

/// `POST /auth/login`, `/auth/refresh` and `/auth/password/change` answer
/// `{accessToken, refreshToken, expiresIn}` (INTEGRATION_CONTRACT §3.1).
class TokenPairDto {
  const TokenPairDto({
    required this.accessToken,
    this.refreshToken,
    this.expiresIn,
  });

  factory TokenPairDto.fromJson(Object? body) {
    const context = 'token pair';
    final json = JsonReader.asObject(body, context: context);
    return TokenPairDto(
      accessToken: JsonReader.requiredString(
        json,
        'accessToken',
        context: context,
      ),
      refreshToken: JsonReader.string(json, 'refreshToken'),
      expiresIn: JsonReader.integer(json, 'expiresIn'),
    );
  }

  final String accessToken;
  final String? refreshToken;

  /// Lifetime of the access token in seconds (900 today).
  final int? expiresIn;
}

/// The answer of `POST /auth/login` (INTEGRATION_CONTRACT §3.9). `verificationRequired` is read before the tokens,
/// then `method`:
/// - `EMAIL`: a 6-digit code was e-mailed, valid `expiresIn` (300 s);
/// - `TOTP_SETUP`: an admin without an authenticator app must link one: `totpSetup` holds the secret and QR code;
/// - `TOTP`: the account's authenticator code (or a recovery code) is needed.
///
/// The same call with the asked code answers the tokens, plus `recoveryCodes` right after a link.
class LoginAnswerDto {
  const LoginAnswerDto.tokens(
    TokenPairDto this.tokens, {
    this.recoveryCodes = const [],
  }) : verificationRequired = false,
       method = null,
       expiresIn = null,
       totpSetup = null;

  const LoginAnswerDto.verification({
    this.method,
    this.expiresIn,
    this.totpSetup,
  }) : tokens = null,
       recoveryCodes = const [],
       verificationRequired = true;

  factory LoginAnswerDto.fromJson(Object? body) {
    const context = 'sign-in';
    final json = JsonReader.asObject(body, context: context);
    if (JsonReader.boolean(json, 'verificationRequired') == true) {
      final setup = JsonReader.optionalObject(json, 'totpSetup');
      return LoginAnswerDto.verification(
        method: JsonReader.string(json, 'method'),
        expiresIn: JsonReader.integer(json, 'expiresIn'),
        totpSetup: setup == null ? null : TotpSetupDto.fromJson(setup),
      );
    }
    return LoginAnswerDto.tokens(
      TokenPairDto.fromJson(json),
      recoveryCodes: recoveryCodesOf(json),
    );
  }

  final TokenPairDto? tokens;
  final bool verificationRequired;

  /// `EMAIL`, `TOTP_SETUP` or `TOTP`. Null from a server older than the authenticator app (an e-mailed code).
  final String? method;

  /// How long the e-mailed code or the pending link is valid, in seconds. Absent for `TOTP`.
  final int? expiresIn;
  final TotpSetupDto? totpSetup;
  final List<String> recoveryCodes;
}

/// `totpSetup` of the sign-in answer, and the answer of `POST /auth/mfa/totp/setup`.
class TotpSetupDto {
  const TotpSetupDto({
    required this.secret,
    required this.otpauthUri,
    this.qrCode,
    this.expiresIn,
  });

  factory TotpSetupDto.fromJson(Object? body) {
    const context = 'authenticator setup';
    final json = JsonReader.asObject(body, context: context);
    return TotpSetupDto(
      secret: JsonReader.requiredString(json, 'secret', context: context),
      otpauthUri: JsonReader.requiredString(
        json,
        'otpauthUri',
        context: context,
      ),
      qrCode: JsonReader.string(json, 'qrCode'),
      expiresIn: JsonReader.integer(json, 'expiresIn'),
    );
  }

  final String secret;
  final String otpauthUri;

  /// `data:image/svg+xml;base64,...`.
  final String? qrCode;
  final int? expiresIn;
}

/// `GET /auth/mfa`.
class MfaStatusDto {
  const MfaStatusDto({
    required this.totpEnabled,
    this.enabledAt,
    this.recoveryCodesLeft,
    this.required,
    this.setupPending,
  });

  factory MfaStatusDto.fromJson(Object? body) {
    final json = JsonReader.asObject(body, context: 'authenticator status');
    return MfaStatusDto(
      totpEnabled: JsonReader.boolean(json, 'totpEnabled') ?? false,
      enabledAt: JsonReader.string(json, 'enabledAt'),
      recoveryCodesLeft: JsonReader.integer(json, 'recoveryCodesLeft'),
      required: JsonReader.boolean(json, 'required'),
      setupPending: JsonReader.boolean(json, 'setupPending'),
    );
  }

  final bool totpEnabled;
  final String? enabledAt;
  final int? recoveryCodesLeft;
  final bool? required;
  final bool? setupPending;
}

/// `recoveryCodes` of an answer: ten `XXXXX-XXXXX` strings, or none.
List<String> recoveryCodesOf(JsonMap json) => _strings(json['recoveryCodes']);

/// `GET /authentication/api/v1/me/permissions`.
class PermissionsDto {
  const PermissionsDto({
    required this.userId,
    this.companyId,
    this.userType,
    this.roles = const [],
    this.permissions = const [],
    this.grants = const [],
    this.loginValue,
  });

  factory PermissionsDto.fromJson(Object? body) {
    const context = 'my permissions';
    final json = JsonReader.asObject(body, context: context);
    final userId = JsonReader.string(json, 'userId');
    if (userId == null) {
      throw AppFailure.malformed(context);
    }
    return PermissionsDto(
      userId: userId,
      companyId: JsonReader.string(json, 'companyId'),
      userType: JsonReader.string(json, 'userType'),
      roles: roleCodes(json['roles']),
      permissions: _strings(json['permissions']),
      grants: [
        for (final grant in JsonReader.objectsAt(
          json,
          'grants',
          context: context,
        ))
          GrantDto.fromJson(grant),
      ],
      loginValue: JsonReader.firstString(json, const [
        'loginValue',
        'email',
        'username',
      ]),
    );
  }

  final String userId;
  final String? companyId;
  final String? userType;
  final List<String> roles;
  final List<String> permissions;
  final List<GrantDto> grants;

  /// The sign-in e-mail, when the answer carries one (the web reads `loginValue`, `email` or `username`).
  final String? loginValue;
}

/// One entry of `grants`.
class GrantDto {
  const GrantDto({
    required this.role,
    this.scopeType,
    this.companyId,
    this.permissions = const [],
  });

  factory GrantDto.fromJson(JsonMap json) {
    final role = roleCodes(json['role']).firstOrNull;
    return GrantDto(
      role: role ?? '',
      scopeType: JsonReader.string(json, 'scopeType'),
      companyId: JsonReader.string(json, 'companyId'),
      permissions: _strings(json['permissions']),
    );
  }

  final String role;
  final String? scopeType;
  final String? companyId;
  final List<String> permissions;
}

/// `GET /authentication/profiles`. The gateway has answered with an object and, earlier, with an array of typed
/// profiles. Both are read: an array yields its active profile (or the first one).
class ProfileDto {
  const ProfileDto({
    this.firstName,
    this.lastName,
    this.phone,
    this.completed,
    this.editable,
    this.email,
  });

  /// Null when the account has no profile yet.
  static ProfileDto? fromJson(Object? body) {
    const context = 'profile';
    if (body == null) {
      return null;
    }
    if (body is List) {
      final profiles = [
        for (final entry in body) JsonReader.asObject(entry, context: context),
      ];
      if (profiles.isEmpty) {
        return null;
      }
      final chosen = profiles
          .where((p) => JsonReader.boolean(p, 'active') == true)
          .firstOrNull;
      return _fromProfile(chosen ?? profiles.first);
    }
    return _fromProfile(JsonReader.asObject(body, context: context));
  }

  static ProfileDto _fromProfile(JsonMap json) {
    final personal =
        JsonReader.optionalObject(json, 'personalInfo') ??
        const <String, dynamic>{};
    final info = JsonReader.optionalObject(personal, 'info') ?? json;
    return ProfileDto(
      firstName: JsonReader.string(info, 'firstName'),
      lastName: JsonReader.string(info, 'lastName'),
      phone: JsonReader.firstString(info, const ['phone', 'mobile']),
      completed: JsonReader.boolean(personal, 'completed'),
      editable: JsonReader.boolean(personal, 'editable'),
      email: JsonReader.string(info, 'email'),
    );
  }

  final String? firstName;
  final String? lastName;
  final String? phone;
  final String? email;

  /// `personalInfo.completed`. Null when the gateway did not say.
  final bool? completed;

  /// `personalInfo.editable`. False until the account is activated.
  final bool? editable;
}

/// Role codes from either a list of strings or a list of objects with `code`, `roleCode`, `role` or `name`.
List<String> roleCodes(Object? value) {
  if (value is! List) {
    return const [];
  }
  final codes = <String>[];
  for (final entry in value) {
    if (entry is String && entry.isNotEmpty) {
      codes.add(entry);
    } else if (entry is JsonMap) {
      final code = JsonReader.firstString(entry, const [
        'code',
        'roleCode',
        'role',
        'name',
      ]);
      if (code != null) {
        codes.add(code);
      }
    }
  }
  return codes;
}

List<String> _strings(Object? value) {
  if (value is! List) {
    return const [];
  }
  return [
    for (final entry in value)
      if (entry is String && entry.isNotEmpty) entry,
  ];
}
