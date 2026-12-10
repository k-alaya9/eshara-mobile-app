import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../../app/app_routes.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/state/view_status.dart';
import '../../../commands/domain/repositories/command_repository.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notification_repository.dart';

typedef InboxNavigate = Future<void> Function(String route, String argument);

/// The notification centre (the bell): the caller's own notifications from `/me/notifications`, newest first, with
/// their read state on the server. Opening one marks it read and opens the record it points at; «mark all read» is
/// one call. The badge is the server's unread count.
class NotificationController extends GetxController {
  NotificationController({
    NotificationRepository? repository,
    CommandRepository? commands,
    InboxNavigate? navigate,
  }) : _injected = repository,
       _injectedCommands = commands,
       _navigate = navigate ?? _toNamed;

  static const pageSize = 20;

  final NotificationRepository? _injected;
  final CommandRepository? _injectedCommands;
  final InboxNavigate _navigate;

  NotificationRepository get _repository =>
      _injected ?? Get.find<NotificationRepository>();

  final status = ViewStatus.idle.obs;
  final notifications = <AppNotification>[].obs;
  final failure = Rxn<AppFailure>();
  final unread = 0.obs;
  final unreadOnly = false.obs;
  final loadingMore = false.obs;
  final markingAll = false.obs;

  int _page = 0;
  bool _hasMore = false;
  bool get hasMore => _hasMore;

  @override
  void onInit() {
    super.onInit();
    // Created when the «more» page first reads the badge.
    unawaited(refreshUnread());
  }

  Future<void> loadFeed() async {
    status.value = ViewStatus.loading;
    failure.value = null;
    try {
      final page = await _repository.inbox(
        size: pageSize,
        unreadOnly: unreadOnly.value,
      );
      _apply(page, replace: true);
    } on AppFailure catch (error) {
      failure.value = error;
      status.value = ViewStatus.error;
    }
  }

  Future<void> loadMore() async {
    if (!_hasMore || loadingMore.value) return;
    loadingMore.value = true;
    try {
      final page = await _repository.inbox(
        page: _page + 1,
        size: pageSize,
        unreadOnly: unreadOnly.value,
      );
      _apply(page, replace: false);
    } on AppFailure catch (error) {
      debugPrint('Notifications: next page failed (${error.kind})');
    } finally {
      loadingMore.value = false;
    }
  }

  Future<void> setUnreadOnly(bool value) async {
    if (unreadOnly.value == value) return;
    unreadOnly.value = value;
    await loadFeed();
  }

  /// The badge alone, for the «more» page.
  Future<void> refreshUnread() async {
    try {
      unread.value = await _repository.unreadCount();
    } on AppFailure catch (error) {
      debugPrint('Notifications: unread count failed (${error.kind})');
    }
  }

  /// Marks the notification read (when it was not) and opens what it points at. A failed mark still opens it.
  Future<void> open(AppNotification notification) async {
    if (!notification.read) {
      _replace(notification.asRead());
      unread.value = unread.value > 0 ? unread.value - 1 : 0;
      try {
        _replace(await _repository.markRead(notification.id));
      } on AppFailure catch (error) {
        debugPrint('Notifications: mark read failed (${error.kind})');
      }
    }
    await _openRoute(notification.route);
  }

  Future<void> markAllRead() async {
    if (markingAll.value) return;
    markingAll.value = true;
    try {
      unread.value = await _repository.markAllRead();
      if (unreadOnly.value) {
        await loadFeed();
      } else {
        notifications.assignAll([for (final n in notifications) n.asRead()]);
      }
    } on AppFailure catch (error) {
      failure.value = error;
    } finally {
      markingAll.value = false;
    }
  }

  void _apply(NotificationInboxPage page, {required bool replace}) {
    _page = page.page;
    _hasMore = page.hasMore;
    unread.value = page.unread;
    if (replace) {
      notifications.assignAll(page.items);
    } else {
      notifications.addAll(page.items);
    }
    status.value = notifications.isEmpty
        ? ViewStatus.empty
        : ViewStatus.success;
  }

  void _replace(AppNotification next) {
    final index = notifications.indexWhere((n) => n.id == next.id);
    if (index >= 0) notifications[index] = next;
  }

  Future<void> _openRoute(NotificationRoute route) async {
    final id = route.targetId;
    if (id.isEmpty) return;
    switch (route.type) {
      case NotificationTargetType.alert:
        await _navigate(AppRoutes.alertDetails, id);
      case NotificationTargetType.incident:
        await _navigate(AppRoutes.incident, id);
      case NotificationTargetType.vehicle:
        await _navigate(AppRoutes.theftActive, id);
      case NotificationTargetType.command:
        // The commands screen is per vehicle, and the notification names the command.
        final commands =
            _injectedCommands ??
            (Get.isRegistered<CommandRepository>()
                ? Get.find<CommandRepository>()
                : null);
        if (commands == null) return;
        try {
          final command = await commands.getCommand(id);
          await _navigate(AppRoutes.commands, command.vehicleId);
        } on AppFailure catch (error) {
          debugPrint('Notification command not opened: ${error.kind}');
        }
      case NotificationTargetType.unknown:
        break;
    }
  }

  static Future<void> _toNamed(String route, String argument) async {
    unawaited(Get.toNamed<void>(route, arguments: argument));
  }
}
