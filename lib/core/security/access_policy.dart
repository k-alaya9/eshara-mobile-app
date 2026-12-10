/// Client-side view of the permissions the server granted the signed-in user.
///
/// Use it to show or hide controls and to skip doomed requests. It is never authorization: the backend decides
/// every action, and a 403 from it wins.
class AccessPolicy {
  const AccessPolicy(this._granted);

  const AccessPolicy.none() : _granted = const {};

  final Set<String> _granted;

  bool can(String permission) => _granted.contains(permission);

  bool canAll(Iterable<String> permissions) => permissions.every(can);

  bool canAny(Iterable<String> permissions) => permissions.any(can);
}
