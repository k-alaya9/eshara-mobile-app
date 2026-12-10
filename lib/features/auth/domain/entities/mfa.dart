/// Authenticator app (TOTP) entities (INTEGRATION_CONTRACT §3.9, authenticator guide 2026-11-18).
///
/// Nothing here may be logged: the secret, the QR code and the recovery codes give access to the account.
library;

/// How the second sign-in step asks for proof.
enum VerificationMethod {
  /// A 6-digit code was e-mailed (`method: EMAIL`).
  email,

  /// An admin without an authenticator app must link one now (`method: TOTP_SETUP`).
  totpSetup,

  /// The account has an authenticator app: its current code, or a recovery code (`method: TOTP`).
  totp,
}

/// A new authenticator link waiting for its first code: from the sign-in's `TOTP_SETUP` step or from
/// `POST /auth/mfa/totp/setup`.
class TotpSetup {
  const TotpSetup({
    required this.secret,
    required this.otpauthUri,
    required this.expiresAt,
    this.qrSvg,
  });

  /// Base32 secret, for typing into the app by hand.
  final String secret;

  /// `otpauth://totp/...`: opens the authenticator app on this phone, or is drawn as a QR code.
  final String otpauthUri;

  /// The server's QR code as SVG markup (decoded from its `data:image/svg+xml;base64,` URI). Null when it could not
  /// be read; the screen then draws nothing and offers the other two ways.
  final String? qrSvg;

  /// The link must be confirmed before this (UTC, `expiresIn` 600 s).
  final DateTime expiresAt;

  /// The secret in groups of four, for reading aloud or typing.
  String get groupedSecret {
    final clean = secret.replaceAll(RegExp(r'\s'), '');
    final groups = <String>[];
    for (var i = 0; i < clean.length; i += 4) {
      groups.add(
        clean.substring(i, i + 4 > clean.length ? clean.length : i + 4),
      );
    }
    return groups.join(' ');
  }
}

/// `GET /auth/mfa`.
class MfaStatus {
  const MfaStatus({
    required this.totpEnabled,
    this.enabledAt,
    this.recoveryCodesLeft = 0,
    this.required = false,
    this.setupPending = false,
  });

  /// Sign-in asks for the app's code.
  final bool totpEnabled;
  final DateTime? enabledAt;
  final int recoveryCodesLeft;

  /// The role needs the app (super admins, company admins): it cannot be turned off.
  final bool required;

  /// A link was started and not confirmed yet.
  final bool setupPending;

  /// Few enough recovery codes left that new ones should be suggested.
  bool get recoveryCodesLow => totpEnabled && recoveryCodesLeft <= 3;
}

/// What proves the user holds the account before an authenticator change: the current app code, or a recovery code.
/// At most one is set.
class SecondFactor {
  const SecondFactor.totp(String this.totpCode) : recoveryCode = null;

  const SecondFactor.recovery(String this.recoveryCode) : totpCode = null;

  final String? totpCode;
  final String? recoveryCode;
}
