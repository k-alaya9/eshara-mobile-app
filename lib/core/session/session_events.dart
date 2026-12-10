import 'dart:async';

/// Why the signed-in session ended on the server side. Mirrors the web client's W09 variants.
enum SessionEndReason { session, revoked, disabled, company, passwordChanged }

/// Maps a server error code to the session end it implies, or null when the code is not about the session.
///
/// `UA000` is a session the server no longer accepts (logged out, replaced by a sign-in elsewhere, account locked);
/// `GATEWAY-001` is a token the Gateway refuses outright; `AUTH-003` is a refresh token that is invalid or expired
/// (INTEGRATION_CONTRACT §3.5). `GATEWAY-002` (expired) is not here: a refresh recovers from it.
SessionEndReason? sessionEndReasonFor(String? code) => switch (code) {
  'UA000' ||
  'GATEWAY-001' ||
  'AUTH-003' ||
  'session_expired' ||
  'expired' => SessionEndReason.session,
  'session_revoked' || 'revoked' => SessionEndReason.revoked,
  'user_disabled' || 'disabled' => SessionEndReason.disabled,
  'company_suspended' => SessionEndReason.company,
  'password_changed' => SessionEndReason.passwordChanged,
  _ => null,
};

/// Tells the rest of the app that the session is over. The network layer raises this; controllers listen.
/// The network layer never touches UI.
class SessionEvents {
  final StreamController<SessionEndReason> _controller =
      StreamController<SessionEndReason>.broadcast();

  Stream<SessionEndReason> get ended => _controller.stream;

  void notifyEnded(SessionEndReason reason) {
    if (!_controller.isClosed) {
      _controller.add(reason);
    }
  }

  Future<void> dispose() => _controller.close();
}
