import 'package:fleet_platform_mobile/features/notifications/data/push/push_payload.dart';
import 'package:fleet_platform_mobile/features/notifications/domain/entities/app_notification.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a typed payload routes to its target', () {
    final route = PushPayload.routeOf({'type': 'incident', 'id': 'i9'});

    expect(route?.type, NotificationTargetType.incident);
    expect(route?.targetId, 'i9');
  });

  test('the typed keys win over the bare id keys', () {
    final route = PushPayload.routeOf({
      'type': 'alert',
      'id': 'a1',
      'incidentId': 'i9',
    });

    expect(route?.type, NotificationTargetType.alert);
  });

  test('a bare id key routes to its screen when there is no type', () {
    expect(
      PushPayload.routeOf({'alertId': 'a2'})?.type,
      NotificationTargetType.alert,
    );
    expect(
      PushPayload.routeOf({'commandId': 'c3'})?.type,
      NotificationTargetType.command,
    );
  });

  test(
    'a payload that names no known target routes nowhere rather than guessing',
    () {
      expect(PushPayload.routeOf({'type': 'unknown-kind', 'id': 'x'}), isNull);
      expect(PushPayload.routeOf({'message': 'hello'}), isNull);
    },
  );
}
