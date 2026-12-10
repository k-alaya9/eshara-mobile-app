import '../entities/auth_session.dart';
import '../entities/sign_in_result.dart';

/// Account, session and profile operations. Implemented over the authentication service.
abstract interface class AuthRepository {
  /// Signs in with an e-mail address or a phone number. On success the tokens are stored: in the keystore when
  /// [rememberMe] is true, in memory only otherwise (the session ends when the app is closed).
  ///
  /// A second step answers [VerificationRequired] with its method: an e-mailed code, an authenticator link to
  /// confirm, or the authenticator's code. The same call with [verificationCode] (or, for the authenticator,
  /// [recoveryCode]) moves to the next step or completes the sign-in. The same call without a code starts over (a
  /// new e-mailed code).
  Future<SignInResult> signIn({
    required String identifier,
    required String password,
    bool rememberMe = true,
    String? verificationCode,
    String? recoveryCode,
  });

  /// The session of the stored tokens, or null when there are none (or the server has ended them).
  /// A network failure is thrown, so the caller can keep the tokens and retry.
  Future<AuthSession?> restoreSession();

  /// Reloads permissions and profile from the server.
  Future<AuthSession> reloadSession();

  /// Ends the session on the server (best effort) and always clears the local tokens.
  Future<void> signOut();

  /// M26 «sign out of every device»: `POST /auth/logout` ends every session of the account (contract §3.3). Unlike
  /// [signOut], a failed call is thrown and the local tokens are kept, so the app never says the other devices are
  /// signed out when the server did not confirm it.
  Future<void> signOutEverywhere();

  Future<AuthSession> completeProfile(ProfileInput input);

  Future<AuthSession> updateProfile(ProfileInput input);

  /// Activates the account with the e-mailed code.
  Future<AuthSession> activateAccount(String code);

  Future<void> resendActivationCode();

  Future<void> requestPasswordReset(String loginValue);

  Future<void> resetPassword({
    required String loginValue,
    required String resetCode,
    required String newPassword,
  });

  /// Changes the password. The server returns a new token pair and the old tokens stop working, so the new pair is
  /// stored immediately.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });
}
