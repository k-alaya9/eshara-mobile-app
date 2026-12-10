import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json_reader.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/entities/notification_preferences.dart';
import '../../domain/repositories/notification_repository.dart';

class NotificationRepositoryImpl implements NotificationRepository {
  const NotificationRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<void> registerDevice({
    required String token,
    required String platform,
    required String appVersion,
    required String locale,
  }) async {
    await _api.post(
      ApiEndpoints.notificationDevices,
      body: {
        'token': token,
        'platform': platform,
        'appVersion': appVersion,
        'locale': locale,
      },
    );
  }

  @override
  Future<void> removeDevice(String token) async {
    await _api.delete(ApiEndpoints.notificationDevice(token));
  }

  @override
  Future<NotificationPreferences> getPreferences() async {
    final body = await _api.get(ApiEndpoints.notificationPreferences);
    return _preferences(
      JsonReader.asObject(body, context: 'notification preferences'),
    );
  }

  @override
  Future<NotificationPreferences> savePreferences(
    NotificationPreferences preferences,
  ) async {
    final body = await _api.put(
      ApiEndpoints.notificationPreferences,
      body: {
        'alerts': preferences.alerts,
        'alertMinSeverity': preferences.alertMinSeverity.wire,
        'incidents': preferences.incidents,
        'commands': preferences.commands,
        'theft': preferences.theft,
      },
    );
    return body is JsonMap ? _preferences(body) : preferences;
  }

  @override
  Future<TestNotificationResult> sendTestNotification() async {
    final body = JsonReader.asObject(
      await _api.post(ApiEndpoints.notificationTest),
      context: 'test notification',
    );
    final devices = JsonReader.objectsAt(
      body,
      'devices',
      context: 'test notification devices',
    );
    final failed = devices
        .where((device) => JsonReader.string(device, 'errorCode') != null)
        .length;
    return TestNotificationResult(
      mode: JsonReader.string(body, 'mode'),
      delivered: devices.length - failed,
      failed: failed,
    );
  }

  @override
  Future<NotificationInboxPage> inbox({
    int page = 0,
    int size = 20,
    bool unreadOnly = false,
  }) async {
    final body = await _api.get(
      ApiEndpoints.notificationInbox,
      query: {'page': page, 'size': size, if (unreadOnly) 'unread': true},
    );
    final result = JsonReader.page(
      body,
      notificationOf,
      context: 'notification inbox',
    );
    final json = JsonReader.asObject(body, context: 'notification inbox');
    return NotificationInboxPage(
      items: result.items,
      page: result.page,
      totalPages: result.totalPages,
      unread: JsonReader.integer(json, 'unread') ?? 0,
    );
  }

  @override
  Future<int> unreadCount() async {
    final body = JsonReader.asObject(
      await _api.get(ApiEndpoints.notificationUnreadCount),
      context: 'notification unread count',
    );
    return JsonReader.integer(body, 'unread') ?? 0;
  }

  @override
  Future<AppNotification> markRead(String id) async {
    return notificationOf(
      JsonReader.asObject(
        await _api.post(ApiEndpoints.notificationRead(id)),
        context: 'notification read',
      ),
    );
  }

  @override
  Future<int> markAllRead() async {
    final body = await _api.post(ApiEndpoints.notificationReadAll);
    return body is JsonMap ? JsonReader.integer(body, 'unread') ?? 0 : 0;
  }

  /// One entry of `/me/notifications`: { id, type alert | incident | vehicle | command, recordId, textKey, title, body,
  /// severity, critical, createdAt, readAt, read }. Like a push it points at a record.
  static AppNotification notificationOf(JsonMap json) {
    return AppNotification(
      id: JsonReader.string(json, 'id') ?? '',
      title:
          JsonReader.string(json, 'title') ??
          JsonReader.string(json, 'textKey') ??
          '',
      body: JsonReader.string(json, 'body'),
      occurredAt: JsonReader.dateTime(json, 'createdAt'),
      route: NotificationRoute(
        type: NotificationTargetType.fromRaw(JsonReader.string(json, 'type')),
        targetId: JsonReader.string(json, 'recordId') ?? '',
      ),
      read:
          JsonReader.boolean(json, 'read') ??
          JsonReader.string(json, 'readAt') != null,
      critical: JsonReader.boolean(json, 'critical') ?? false,
      severity: JsonReader.string(json, 'severity'),
    );
  }

  static NotificationPreferences _preferences(JsonMap json) {
    return NotificationPreferences(
      alerts: JsonReader.boolean(json, 'alerts') ?? true,
      alertMinSeverity: AlertSeverityLevel.fromRaw(
        JsonReader.string(json, 'alertMinSeverity'),
      ),
      incidents: JsonReader.boolean(json, 'incidents') ?? true,
      commands: JsonReader.boolean(json, 'commands') ?? true,
      theft: JsonReader.boolean(json, 'theft') ?? true,
    );
  }
}
