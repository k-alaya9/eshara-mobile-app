import '../../../../core/device/session_device.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/storage/token_storage.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/mfa.dart';
import '../../domain/entities/sign_in_result.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';
import '../models/auth_models.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required this.remote,
    required this.tokens,
    this.device,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final AuthRemoteDataSource remote;
  final TokenStorage tokens;

  /// The phone's details sent with every sign-in call, so the sessions list can name it. Null: none are sent.
  final SessionDeviceSource? device;
  final DateTime Function() _clock;

  /// How long the e-mailed code lasts when the server does not say (the contract's `expiresIn: 300`).
  static const _verificationSeconds = 300;

  /// How long a pending authenticator link lasts when the server does not say (`expiresIn: 600`).
  static const _setupSeconds = 600;

  @override
  Future<SignInResult> signIn({
    required String identifier,
    required String password,
    bool rememberMe = true,
    String? verificationCode,
    String? recoveryCode,
  }) async {
    final value = identifier.trim();
    final code = _clean(verificationCode);
    final answer = await remote.login(
      loginType: value.contains('@') ? 'EMAIL' : 'PHONE',
      loginValue: value,
      password: password,
      verificationCode: code,
      recoveryCode: code == null ? _clean(recoveryCode) : null,
      device: await device?.read(),
    );
    final pair = answer.tokens;
    if (answer.verificationRequired || pair == null) {
      return _verificationOf(answer);
    }
    await tokens.setPersistent(rememberMe);
    await _store(pair);
    try {
      return SignedIn(
        await _loadSession(),
        recoveryCodes: answer.recoveryCodes,
      );
    } on AppFailure {
      // A session that cannot be loaded must not stay half-stored.
      await tokens.clear();
      rethrow;
    }
  }

  @override
  Future<AuthSession?> restoreSession() async {
    if (await tokens.read() == null) {
      return null;
    }
    try {
      return await _loadSession();
    } on AppFailure catch (failure) {
      // The server has ended the session: the stored tokens are useless, so the caller starts signed out.
      if (failure.kind == FailureKind.unauthorized ||
          failure.kind == FailureKind.sessionEnded) {
        await tokens.clear();
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<AuthSession> reloadSession() => _loadSession();

  @override
  Future<void> signOut() async {
    try {
      if (await tokens.read() != null) {
        await remote.logout();
      }
    } on AppFailure {
      // The server may already have dropped the session. The local sign-out still has to happen.
    } finally {
      await tokens.clear();
    }
  }

  @override
  Future<void> signOutEverywhere() async {
    await remote.logout();
    await tokens.clear();
  }

  @override
  Future<AuthSession> completeProfile(ProfileInput input) async {
    await remote.completeProfile(
      firstName: input.firstName.trim(),
      lastName: input.lastName.trim(),
      phone: _cleanPhone(input.phone),
    );
    return _loadSession();
  }

  @override
  Future<AuthSession> updateProfile(ProfileInput input) async {
    await remote.updateProfile(
      firstName: input.firstName.trim(),
      lastName: input.lastName.trim(),
      phone: _cleanPhone(input.phone),
    );
    return _loadSession();
  }

  @override
  Future<AuthSession> activateAccount(String code) async {
    // 204: the tokens of the session stay valid, so only the session is reloaded.
    await remote.activate(code.trim());
    return _loadSession();
  }

  @override
  Future<void> resendActivationCode() => remote.resendActivation();

  @override
  Future<void> requestPasswordReset(String loginValue) =>
      remote.forgotPassword(loginValue.trim());

  @override
  Future<void> resetPassword({
    required String loginValue,
    required String resetCode,
    required String newPassword,
  }) {
    return remote.resetPassword(
      loginValue: loginValue.trim(),
      resetCode: resetCode.trim(),
      newPassword: newPassword,
    );
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final pair = await remote.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    await _store(pair);
  }

  VerificationRequired _verificationOf(LoginAnswerDto answer) {
    final now = _clock().toUtc();
    final setupDto = answer.totpSetup;
    switch (answer.method?.toUpperCase()) {
      case 'TOTP':
        return const VerificationRequired(
          null,
          method: VerificationMethod.totp,
        );
      case 'TOTP_SETUP':
        if (setupDto == null) {
          throw AppFailure.malformed('sign-in');
        }
        final setup = totpSetupOf(
          setupDto,
          now: now,
          fallback: answer.expiresIn,
        );
        return VerificationRequired(
          setup.expiresAt,
          method: VerificationMethod.totpSetup,
          setup: setup,
        );
      default:
        final seconds = answer.expiresIn ?? _verificationSeconds;
        return VerificationRequired(now.add(Duration(seconds: seconds)));
    }
  }

  /// The domain form of a setup answer: the QR code's SVG is decoded here so screens only draw it.
  static TotpSetup totpSetupOf(
    TotpSetupDto dto, {
    required DateTime now,
    int? fallback,
  }) {
    final seconds = dto.expiresIn ?? fallback ?? _setupSeconds;
    return TotpSetup(
      secret: dto.secret,
      otpauthUri: dto.otpauthUri,
      qrSvg: svgOfDataUri(dto.qrCode),
      expiresAt: now.toUtc().add(Duration(seconds: seconds)),
    );
  }

  /// The markup of a `data:image/svg+xml;base64,...` (or URL-encoded) URI. Null when it is not one.
  static String? svgOfDataUri(String? uri) {
    if (uri == null || !uri.startsWith('data:image/svg+xml')) {
      return null;
    }
    try {
      final text = UriData.parse(uri).contentAsString();
      return text.contains('<svg') ? text : null;
    } on FormatException {
      return null;
    }
  }

  static String? _clean(String? code) {
    final value = code?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  Future<void> _store(TokenPairDto pair) {
    return tokens.save(
      AuthTokens.issued(
        accessToken: pair.accessToken,
        refreshToken: pair.refreshToken,
        expiresIn: pair.expiresIn,
        now: _clock(),
      ),
    );
  }

  /// Builds the session the way the web client does. The profile is read first: an account that still needs
  /// activation may be refused by `me/permissions`, so its permissions are not requested.
  Future<AuthSession> _loadSession() async {
    final profileDto = await remote.profile();
    var profile = profileDto == null ? null : _profileOf(profileDto);
    final activationRequired = profileDto?.editable == false;
    final profileIncomplete =
        !activationRequired &&
        (profileDto == null || profileDto.completed == false);

    if (activationRequired) {
      return AuthSession(
        user: const AppUser(id: ''),
        profile: profile,
        activationRequired: true,
      );
    }

    final permissions = await remote.myPermissions();
    if (profile != null && profile.email == null) {
      profile = UserProfile(
        firstName: profile.firstName,
        lastName: profile.lastName,
        phone: profile.phone,
        completed: profile.completed,
        editable: profile.editable,
        email: permissions.loginValue,
      );
    }
    var roles = permissions.roles;
    if (roles.isEmpty) {
      roles = await remote.userRoles(permissions.userId);
    }

    return AuthSession(
      user: AppUser(
        id: permissions.userId,
        companyId: permissions.companyId,
        userType: permissions.userType,
        roles: roles.toSet(),
        permissions: permissions.permissions.toSet(),
        grants: [
          for (final grant in permissions.grants)
            AccessGrant(
              role: grant.role,
              scopeType: grant.scopeType,
              companyId: grant.companyId,
              permissions: grant.permissions.toSet(),
            ),
        ],
      ),
      profile: profile,
      profileIncomplete: profileIncomplete,
    );
  }

  static UserProfile _profileOf(ProfileDto dto) {
    return UserProfile(
      firstName: dto.firstName,
      lastName: dto.lastName,
      phone: dto.phone,
      completed: dto.completed ?? false,
      editable: dto.editable ?? true,
      email: dto.email,
    );
  }

  static String? _cleanPhone(String? phone) {
    final value = phone?.trim();
    return value == null || value.isEmpty ? null : value;
  }
}
