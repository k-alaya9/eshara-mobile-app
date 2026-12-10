/// What a notification points at, so the UI can open the right screen.
enum NotificationTargetType {
  alert,
  incident,
  vehicle,
  command,
  unknown;

  static NotificationTargetType fromRaw(String? raw) =>
      switch (raw?.toLowerCase()) {
        'alert' => alert,
        'incident' => incident,
        'vehicle' => vehicle,
        'command' => command,
        _ => unknown,
      };
}

/// Where a notification leads.
class NotificationRoute {
  const NotificationRoute({required this.type, required this.targetId});

  final NotificationTargetType type;
  final String targetId;
}

/// An in-app notification: one entry of the caller's notification centre (`/me/notifications`). Operating-system
/// push messages are a separate channel and are parsed by `PushPayload`.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.occurredAt,
    required this.route,
    this.body,
    this.isOpen = true,
    this.read = false,
    this.critical = false,
    this.severity,
  });

  final String id;
  final String title;
  final String? body;
  final DateTime? occurredAt;
  final NotificationRoute route;

  /// The underlying alert is still open on the server.
  final bool isOpen;

  /// Read on the server (`readAt` set).
  final bool read;

  /// A critical alert or theft: drawn in the danger colour.
  final bool critical;

  /// The alert's severity as sent (LOW … CRITICAL), when the notification is about an alert.
  final String? severity;

  AppNotification asRead() => AppNotification(
    id: id,
    title: title,
    body: body,
    occurredAt: occurredAt,
    route: route,
    isOpen: isOpen,
    read: true,
    critical: critical,
    severity: severity,
  );
}

/// A page of the notification centre, with the caller's unread count (for the badge).
class NotificationInboxPage {
  const NotificationInboxPage({
    required this.items,
    required this.page,
    required this.totalPages,
    required this.unread,
  });

  final List<AppNotification> items;
  final int page;
  final int totalPages;
  final int unread;

  bool get hasMore => page + 1 < totalPages;
}
