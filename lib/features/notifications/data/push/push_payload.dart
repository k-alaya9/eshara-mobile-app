import '../../domain/entities/app_notification.dart';

/// Reads the data payload of an operating-system push message (FCM on Android, APNs on iOS) into a route.
///
/// It accepts the keys `type` and `id` (or `alertId`, `incidentId`, `vehicleId`, `commandId`) and returns null when
/// the payload names no known target. Nothing is routed on a guess.
abstract final class PushPayload {
  static NotificationRoute? routeOf(Map<String, Object?> data) {
    final typed = _typed(data);
    if (typed != null) {
      return typed;
    }
    if (_text(data['alertId']) case final id?) {
      return NotificationRoute(
        type: NotificationTargetType.alert,
        targetId: id,
      );
    }
    if (_text(data['incidentId']) case final id?) {
      return NotificationRoute(
        type: NotificationTargetType.incident,
        targetId: id,
      );
    }
    if (_text(data['commandId']) case final id?) {
      return NotificationRoute(
        type: NotificationTargetType.command,
        targetId: id,
      );
    }
    if (_text(data['vehicleId']) case final id?) {
      return NotificationRoute(
        type: NotificationTargetType.vehicle,
        targetId: id,
      );
    }
    return null;
  }

  static NotificationRoute? _typed(Map<String, Object?> data) {
    final type = NotificationTargetType.fromRaw(_text(data['type']));
    final id = _text(data['id']);
    if (type == NotificationTargetType.unknown || id == null) {
      return null;
    }
    return NotificationRoute(type: type, targetId: id);
  }

  static String? _text(Object? value) {
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    if (value is num) {
      return value.toString();
    }
    return null;
  }
}
