/// The lowest alert severity that still sends a push.
enum AlertSeverityLevel {
  low,
  medium,
  high,
  critical;

  String get wire => name.toUpperCase();

  static AlertSeverityLevel fromRaw(String? raw) =>
      switch (raw?.toUpperCase()) {
        'LOW' => low,
        'HIGH' => high,
        'CRITICAL' => critical,
        _ => medium,
      };
}

/// What this user wants to be notified about (`/notifications/api/v1/me/preferences`).
class NotificationPreferences {
  const NotificationPreferences({
    required this.alerts,
    required this.alertMinSeverity,
    required this.incidents,
    required this.commands,
    required this.theft,
  });

  final bool alerts;
  final AlertSeverityLevel alertMinSeverity;
  final bool incidents;
  final bool commands;
  final bool theft;

  NotificationPreferences copyWith({
    bool? alerts,
    AlertSeverityLevel? alertMinSeverity,
    bool? incidents,
    bool? commands,
    bool? theft,
  }) => NotificationPreferences(
    alerts: alerts ?? this.alerts,
    alertMinSeverity: alertMinSeverity ?? this.alertMinSeverity,
    incidents: incidents ?? this.incidents,
    commands: commands ?? this.commands,
    theft: theft ?? this.theft,
  );
}

/// The answer of the test notification.
class TestNotificationResult {
  const TestNotificationResult({
    required this.mode,
    required this.delivered,
    required this.failed,
  });

  final String? mode;

  /// Devices the server handed the message to, and devices it reported an error for.
  final int delivered;
  final int failed;

  /// The server only validated the message (FCM `validate_only`), so nothing reaches the phone.
  bool get dryRun => mode?.toUpperCase().contains('DRY') ?? false;
}
