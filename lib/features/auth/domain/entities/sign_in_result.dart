import 'auth_session.dart';
import 'mfa.dart';

/// The outcome of one sign-in call.
sealed class SignInResult {
  const SignInResult();
}

/// The tokens are stored and the session is loaded.
final class SignedIn extends SignInResult {
  const SignedIn(this.session, {this.recoveryCodes = const []});

  final AuthSession session;

  /// Ten recovery codes, only right after an authenticator app was linked during this sign-in. The server never
  /// sends them again, so they must be shown before anything else.
  final List<String> recoveryCodes;
}

/// The sign-in needs a second step. Sign in again with the same e-mail and password and the asked proof. Nothing is
/// stored yet.
final class VerificationRequired extends SignInResult {
  const VerificationRequired(
    this.expiresAt, {
    this.method = VerificationMethod.email,
    this.setup,
  });

  final VerificationMethod method;

  /// When the e-mailed code ([VerificationMethod.email]) or the pending link ([VerificationMethod.totpSetup])
  /// expires. Null for [VerificationMethod.totp]: the app shows a new code every 30 s.
  final DateTime? expiresAt;

  /// The link to confirm, for [VerificationMethod.totpSetup].
  final TotpSetup? setup;
}
