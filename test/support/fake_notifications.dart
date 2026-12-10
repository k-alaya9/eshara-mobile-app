import 'dart:async';

import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/features/notifications/data/push/push_messaging.dart';
import 'package:fleet_platform_mobile/features/notifications/domain/entities/app_notification.dart';
import 'package:fleet_platform_mobile/features/notifications/domain/entities/notification_preferences.dart';
import 'package:fleet_platform_mobile/features/notifications/domain/repositories/notification_repository.dart';

/// A [PushMessaging] driven by the test.
class FakePushMessaging implements PushMessaging {
  String? currentToken = 'token-1';
  bool granted = true;
  int permissionRequests = 0;
  PushMessage? launchMessage;

  final refreshes = StreamController<String>.broadcast();
  final foreground = StreamController<PushMessage>.broadcast();
  final opened = StreamController<PushMessage>.broadcast();

  @override
  String get platform => 'ANDROID';

  @override
  Future<void> requestPermission() async => permissionRequests++;

  @override
  Future<bool> permissionGranted() async => granted;

  @override
  Future<String?> token() async => currentToken;

  @override
  Stream<String> get tokenRefreshes => refreshes.stream;

  @override
  Stream<PushMessage> get foregroundMessages => foreground.stream;

  @override
  Stream<PushMessage> get openedMessages => opened.stream;

  @override
  Future<PushMessage?> initialMessage() async => launchMessage;
}

/// A [NotificationRepository] scripted by the test.
class FakeNotificationRepository implements NotificationRepository {
  final List<Map<String, String>> registered = [];
  final List<String> removed = [];
  final List<NotificationPreferences> saved = [];

  AppFailure? registerFailure;
  AppFailure? saveFailure;
  AppFailure? loadFailure;
  AppFailure? testFailure;
  void Function()? onRemove;

  NotificationPreferences preferences = const NotificationPreferences(
    alerts: true,
    alertMinSeverity: AlertSeverityLevel.medium,
    incidents: true,
    commands: false,
    theft: true,
  );
  TestNotificationResult testResult = const TestNotificationResult(
    mode: 'LIVE',
    delivered: 1,
    failed: 0,
  );

  @override
  Future<void> registerDevice({
    required String token,
    required String platform,
    required String appVersion,
    required String locale,
  }) async {
    final failure = registerFailure;
    if (failure != null) throw failure;
    registered.add({
      'token': token,
      'platform': platform,
      'appVersion': appVersion,
      'locale': locale,
    });
  }

  @override
  Future<void> removeDevice(String token) async {
    onRemove?.call();
    removed.add(token);
  }

  @override
  Future<NotificationPreferences> getPreferences() async {
    final failure = loadFailure;
    if (failure != null) throw failure;
    return preferences;
  }

  @override
  Future<NotificationPreferences> savePreferences(
    NotificationPreferences next,
  ) async {
    final failure = saveFailure;
    if (failure != null) throw failure;
    saved.add(next);
    return preferences = next;
  }

  @override
  Future<TestNotificationResult> sendTestNotification() async {
    final failure = testFailure;
    if (failure != null) throw failure;
    return testResult;
  }

  /// The notification centre, newest first; [pageSize] items per page.
  List<AppNotification> inboxItems = [];
  int pageSize = 20;
  AppFailure? inboxFailure;
  final List<String> markedRead = [];
  int readAllCalls = 0;

  int get _unread => inboxItems.where((n) => !n.read).length;

  @override
  Future<NotificationInboxPage> inbox({
    int page = 0,
    int size = 20,
    bool unreadOnly = false,
  }) async {
    final failure = inboxFailure;
    if (failure != null) throw failure;
    final all = unreadOnly
        ? inboxItems.where((n) => !n.read).toList()
        : inboxItems;
    final start = page * pageSize;
    final items = all.skip(start).take(pageSize).toList();
    return NotificationInboxPage(
      items: items,
      page: page,
      totalPages: (all.length / pageSize).ceil(),
      unread: _unread,
    );
  }

  @override
  Future<int> unreadCount() async => _unread;

  @override
  Future<AppNotification> markRead(String id) async {
    markedRead.add(id);
    final index = inboxItems.indexWhere((n) => n.id == id);
    final read = inboxItems[index].asRead();
    inboxItems[index] = read;
    return read;
  }

  @override
  Future<int> markAllRead() async {
    readAllCalls++;
    inboxItems = [for (final n in inboxItems) n.asRead()];
    return 0;
  }
}
