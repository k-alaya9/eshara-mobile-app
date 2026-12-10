import '../entities/app_notification.dart';
import '../entities/notification_preferences.dart';

/// The notification service, through the gateway. Every call needs a session and no special permission.
abstract interface class NotificationRepository {
  /// Registers this phone for the signed-in session. Sent again after a sign-in, a password change or a new token.
  Future<void> registerDevice({
    required String token,
    required String platform,
    required String appVersion,
    required String locale,
  });

  /// Removes this phone at sign-out.
  Future<void> removeDevice(String token);

  Future<NotificationPreferences> getPreferences();

  /// Saves every field: the server accepts only the complete set.
  Future<NotificationPreferences> savePreferences(
    NotificationPreferences preferences,
  );

  /// Sends a test notification to this user's devices. `NOTIFICATION-002` (404) means no device is registered.
  Future<TestNotificationResult> sendTestNotification();

  /// The caller's notification centre, newest first. [unreadOnly] keeps the unread ones.
  Future<NotificationInboxPage> inbox({
    int page = 0,
    int size = 20,
    bool unreadOnly = false,
  });

  /// The bell's badge.
  Future<int> unreadCount();

  /// Marks one notification read; returns it as the server now has it.
  Future<AppNotification> markRead(String id);

  /// Marks every notification read; returns the unread count left (0 unless new ones arrived meanwhile).
  Future<int> markAllRead();
}
