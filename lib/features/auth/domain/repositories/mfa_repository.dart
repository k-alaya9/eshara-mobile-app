import '../entities/mfa.dart';

/// The signed-in user's authenticator app (`/auth/mfa…`, INTEGRATION_CONTRACT §3.9). Every call needs a session.
abstract interface class MfaRepository {
  Future<MfaStatus> status();

  /// Starts linking an app, or a new phone. [factor] is needed when an app is already on; the old app keeps working
  /// until the new one is confirmed.
  Future<TotpSetup> startSetup({
    required String password,
    SecondFactor? factor,
  });

  /// The new app's first code, within 10 minutes of [startSetup]. Answers the ten recovery codes, shown once.
  Future<List<String>> confirmSetup(String totpCode);

  /// Turns the app off (not for roles that need it: 403 `AUTH-032`).
  Future<void> disable({
    required String password,
    required SecondFactor factor,
  });

  /// Ten new recovery codes; the old ones stop working.
  Future<List<String>> regenerateRecoveryCodes(SecondFactor factor);
}
