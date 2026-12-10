import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/features/account/domain/sessions.dart';

/// A [SessionRepository] over a scripted list. [listFailure] answers the list (403 for a company account, say).
class FakeSessionRepository implements SessionRepository {
  List<AccountSession> sessions = [];
  AppFailure? listFailure;
  AppFailure? endFailure;
  final List<({String userId, String sessionId})> ended = [];

  @override
  Future<List<AccountSession>> ownSessions(String userId) async {
    if (listFailure case final failure?) {
      throw failure;
    }
    return [
      for (final s in sessions)
        if (s.userId == userId) s,
    ];
  }

  @override
  Future<void> endSession({
    required String userId,
    required String sessionId,
  }) async {
    ended.add((userId: userId, sessionId: sessionId));
    if (endFailure case final failure?) {
      throw failure;
    }
    sessions.removeWhere((s) => s.sessionId == sessionId);
  }
}
