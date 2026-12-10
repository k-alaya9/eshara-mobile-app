/// The one-time token of `POST /auth/reauth`, for one sensitive operation (S07).
class ReauthToken {
  const ReauthToken({required this.value, required this.expiresAt});

  final String value;
  final DateTime expiresAt;

  @override
  String toString() => 'ReauthToken(<redacted>)';
}

/// Checks the signed-in user's password before a sensitive action (theft mode, a vehicle command). The token goes with
/// that one action in `X-Reauth-Token`.
abstract interface class Reauthenticator {
  /// [operation] names the action, for example `theft.activate:173` or `command:ENGINE_STOP:173`. A wrong password is
  /// `unauthorized`; it never ends the session.
  Future<ReauthToken> reauthenticate({
    required String password,
    required String operation,
  });
}
