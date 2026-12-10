import 'package:dio/dio.dart';
import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/core/network/api_client.dart';
import 'package:fleet_platform_mobile/core/state/view_status.dart';
import 'package:fleet_platform_mobile/features/notifications/data/repositories/notification_repository_impl.dart';
import 'package:fleet_platform_mobile/features/notifications/domain/entities/notification_preferences.dart';
import 'package:fleet_platform_mobile/features/notifications/presentation/controllers/notification_settings_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../../support/fake_notifications.dart';

/// Records what is sent and answers with [answer].
class _RecordingApi implements ApiClient {
  _RecordingApi(this.answer);

  final Object? answer;
  final List<(String, String, Object?)> calls = [];

  @override
  Future<Object?> get(
    String path, {
    Map<String, Object?>? query,
    CancelToken? cancelToken,
    Map<String, String>? headers,
  }) async {
    calls.add(('GET', path, null));
    return answer;
  }

  @override
  Future<Object?> post(
    String path, {
    Object? body,
    Map<String, String>? headers,
    Map<String, Object?> extra = const {},
    CancelToken? cancelToken,
  }) async {
    calls.add(('POST', path, body));
    return answer;
  }

  @override
  Future<Object?> put(
    String path, {
    Object? body,
    Map<String, Object?> extra = const {},
  }) async {
    calls.add(('PUT', path, body));
    return answer;
  }

  @override
  Future<Object?> delete(
    String path, {
    Map<String, Object?>? query,
    Map<String, Object?> extra = const {},
  }) async {
    calls.add(('DELETE', path, null));
    return answer;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('the notification service contract', () {
    test('registers the phone with the four documented fields', () async {
      final api = _RecordingApi({'id': 1});

      await NotificationRepositoryImpl(api).registerDevice(
        token: 'abc',
        platform: 'ANDROID',
        appVersion: '1.0.0',
        locale: 'ar',
      );

      final (method, path, body) = api.calls.single;
      expect(method, 'POST');
      expect(path, '/notifications/api/v1/devices');
      expect(body, {
        'token': 'abc',
        'platform': 'ANDROID',
        'appVersion': '1.0.0',
        'locale': 'ar',
      });
    });

    test('encodes the token in the path when removing a device', () async {
      final api = _RecordingApi(null);

      await NotificationRepositoryImpl(api).removeDevice('a:b/c');

      expect(api.calls.single.$2, '/notifications/api/v1/devices/a%3Ab%2Fc');
    });

    test('reads the preferences', () async {
      final api = _RecordingApi({
        'alerts': false,
        'alertMinSeverity': 'CRITICAL',
        'incidents': true,
        'commands': false,
        'theft': true,
        'updatedAt': '2026-11-18T10:00:00Z',
      });

      final read = await NotificationRepositoryImpl(api).getPreferences();

      expect(read.alerts, isFalse);
      expect(read.alertMinSeverity, AlertSeverityLevel.critical);
      expect(read.commands, isFalse);
    });

    test('saves every preference field', () async {
      final api = _RecordingApi(null);

      await NotificationRepositoryImpl(api).savePreferences(
        const NotificationPreferences(
          alerts: true,
          alertMinSeverity: AlertSeverityLevel.high,
          incidents: false,
          commands: true,
          theft: true,
        ),
      );

      expect(api.calls.single.$3, {
        'alerts': true,
        'alertMinSeverity': 'HIGH',
        'incidents': false,
        'commands': true,
        'theft': true,
      });
    });

    test('counts the devices a test notification failed on', () async {
      final api = _RecordingApi({
        'eventId': 'e1',
        'mode': 'LIVE',
        'devices': [
          {'deviceId': 1, 'status': 'SENT', 'errorCode': null},
          {'deviceId': 2, 'status': 'FAILED', 'errorCode': 'UNREGISTERED'},
        ],
      });

      final result = await NotificationRepositoryImpl(api)
          .sendTestNotification();

      expect(result.delivered, 1);
      expect(result.failed, 1);
      expect(result.dryRun, isFalse);
    });
  });

  group('M25', () {
    late FakeNotificationRepository repository;
    late FakePushMessaging messaging;

    NotificationSettingsController open() => Get.put(
      NotificationSettingsController(
        repository: repository,
        messaging: messaging,
      ),
    );

    setUp(() {
      Get.testMode = true;
      repository = FakeNotificationRepository();
      messaging = FakePushMessaging();
      addTearDown(Get.reset);
    });

    test('loads the saved preferences', () async {
      final controller = open();
      await pumpEventQueue();

      expect(controller.status.value, ViewStatus.success);
      expect(controller.preferences.value?.commands, isFalse);
      expect(controller.blockedByPhone.value, isFalse);
    });

    test('says when the phone blocks notifications', () async {
      messaging.granted = false;
      final controller = open();
      await pumpEventQueue();

      expect(controller.blockedByPhone.value, isTrue);
    });

    test('a load failure is an error state', () async {
      repository.loadFailure = const AppFailure(
        kind: FailureKind.network,
        message: 'offline',
      );
      final controller = open();
      await pumpEventQueue();

      expect(controller.status.value, ViewStatus.error);
    });

    test('saves a change', () async {
      final controller = open();
      await pumpEventQueue();

      await controller.save(
        controller.preferences.value!.copyWith(commands: true),
      );

      expect(repository.saved.single.commands, isTrue);
      expect(controller.preferences.value?.commands, isTrue);
    });

    test('a refused change is put back', () async {
      final controller = open();
      await pumpEventQueue();
      repository.saveFailure = const AppFailure(
        kind: FailureKind.validation,
        message: 'bad',
        statusCode: 400,
        code: 'NOTIFICATION-001',
      );

      await controller.save(
        controller.preferences.value!.copyWith(commands: true),
      );

      expect(controller.preferences.value?.commands, isFalse);
      expect(controller.notice.value, NotificationSettingsNotice.saveFailed);
    });

    test('reports each outcome of the test notification', () async {
      final controller = open();
      await pumpEventQueue();

      await controller.sendTest();
      expect(controller.notice.value, NotificationSettingsNotice.testSent);

      repository.testResult = const TestNotificationResult(
        mode: 'DRY_RUN',
        delivered: 1,
        failed: 0,
      );
      await controller.sendTest();
      expect(controller.notice.value, NotificationSettingsNotice.testDryRun);

      repository.testResult = const TestNotificationResult(
        mode: 'LIVE',
        delivered: 0,
        failed: 1,
      );
      await controller.sendTest();
      expect(controller.notice.value, NotificationSettingsNotice.testFailed);

      repository.testFailure = const AppFailure(
        kind: FailureKind.notFound,
        message: 'no device',
        statusCode: 404,
        code: 'NOTIFICATION-002',
      );
      await controller.sendTest();
      expect(controller.notice.value, NotificationSettingsNotice.testNoDevice);
    });
  });
}
