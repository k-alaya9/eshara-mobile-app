import 'package:fleet_platform_mobile/app/app_routes.dart';
import 'package:fleet_platform_mobile/core/connectivity/connectivity_service.dart';
import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/core/localization/locale_controller.dart';
import 'package:fleet_platform_mobile/core/session/session_events.dart';
import 'package:fleet_platform_mobile/core/storage/app_preferences.dart';
import 'package:fleet_platform_mobile/features/auth/presentation/controllers/auth_controller.dart';
import 'package:fleet_platform_mobile/features/commands/domain/entities/vehicle_command.dart';
import 'package:fleet_platform_mobile/features/notifications/data/push/push_messaging.dart';
import 'package:fleet_platform_mobile/features/notifications/presentation/controllers/push_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth_repository.dart';
import '../../support/fake_commands.dart';
import '../../support/fake_notifications.dart';

void main() {
  late FakePushMessaging messaging;
  late FakeNotificationRepository repository;
  late FakeAuthRepository authRepository;
  late FakeCommandRepository commands;
  late AuthController auth;
  late LocaleController locale;
  late ConnectivityService connectivity;
  late List<(String, String)> opened;
  late List<PushMessage> banners;

  PushController start() {
    return Get.put<PushController>(
      PushController(
        messaging: messaging,
        repository: repository,
        auth: auth,
        locale: locale,
        connectivity: connectivity,
        commands: commands,
        navigate: (route, argument) async => opened.add((route, argument)),
        banner: (message, onTap) => banners.add(message),
      ),
    );
  }

  setUp(() {
    Get.testMode = true;
    messaging = FakePushMessaging();
    repository = FakeNotificationRepository();
    authRepository = FakeAuthRepository();
    commands = FakeCommandRepository();
    opened = [];
    banners = [];
    auth = Get.put<AuthController>(
      AuthController(
        repository: authRepository,
        sessionEvents: SessionEvents(),
      ),
    );
    locale = Get.put<LocaleController>(
      LocaleController(
        preferences: MemoryAppPreferences(
          languageCode: 'ar',
          welcomeSeen: true,
        ),
      ),
    );
    connectivity = ConnectivityService(
      changes: const Stream<bool>.empty(),
      check: () async => true,
      initial: true,
    );
    addTearDown(() async {
      await Get.deleteAll(force: true);
      Get.reset();
    });
  });

  test(
    'signing in registers this phone with the notification service',
    () async {
      start();
      auth.applySession(managerSession());
      await pumpEventQueue();

      expect(repository.registered, hasLength(1));
      expect(repository.registered.single['token'], 'token-1');
      expect(repository.registered.single['platform'], 'ANDROID');
      expect(repository.registered.single['locale'], 'ar');
      expect(repository.registered.single['appVersion'], isNotEmpty);
    },
  );

  test('nothing is registered before a sign-in', () async {
    start();
    await pumpEventQueue();

    expect(repository.registered, isEmpty);
  });

  test('a new token and a new language register the phone again', () async {
    start();
    auth.applySession(managerSession());
    await pumpEventQueue();

    messaging.refreshes.add('token-2');
    await pumpEventQueue();
    expect(repository.registered.last['token'], 'token-2');

    await locale.setLanguage('en');
    await pumpEventQueue();
    expect(repository.registered.last['locale'], 'en');
    expect(repository.registered, hasLength(3));
  });

  test('a password change registers the phone for the new session', () async {
    final push = start();
    auth.applySession(managerSession());
    await pumpEventQueue();

    await push.refreshDevice();

    expect(repository.registered, hasLength(2));
  });

  test(
    'a failed registration is sent again when the network returns',
    () async {
      repository.registerFailure = const AppFailure(
        kind: FailureKind.network,
        message: 'offline',
      );
      start();
      auth.applySession(managerSession());
      await pumpEventQueue();
      expect(repository.registered, isEmpty);

      repository.registerFailure = null;
      connectivity.online.value = false;
      await pumpEventQueue();
      connectivity.online.value = true;
      await pumpEventQueue();

      expect(repository.registered, hasLength(1));
    },
  );

  test(
    'signing out removes the phone while the session is still valid',
    () async {
      start();
      auth.applySession(managerSession());
      await pumpEventQueue();
      int? signOutsAtRemoval;
      repository.onRemove = () =>
          signOutsAtRemoval = authRepository.signOutCalls;

      await auth.signOut();

      expect(repository.removed, ['token-1']);
      expect(signOutsAtRemoval, 0);
      expect(authRepository.signOutCalls, 1);
    },
  );

  group('tapping a notification', () {
    Future<PushController> atHome() async {
      final push = start();
      auth.applySession(managerSession());
      await push.homeOpened();
      return push;
    }

    Future<void> tap(Map<String, Object?> data) async {
      messaging.opened.add(PushMessage(data: data));
      await pumpEventQueue();
    }

    test('opens the screen named by type and id', () async {
      await atHome();

      await tap({'type': 'alert', 'id': '11'});
      await tap({'type': 'incident', 'id': '22'});
      await tap({'type': 'vehicle', 'id': '33'});

      expect(opened, [
        (AppRoutes.alertDetails, '11'),
        (AppRoutes.incident, '22'),
        (AppRoutes.theftActive, '33'),
      ]);
    });

    test('a command opens the commands of its vehicle', () async {
      commands.commands = [
        const VehicleCommand(
          id: '44',
          vehicleId: 'v9',
          commandType: 'LOCK',
          status: CommandStatus.queued,
          statusRaw: 'QUEUED',
        ),
      ];
      await atHome();

      await tap({'type': 'command', 'id': '44'});

      expect(opened, [(AppRoutes.commands, 'v9')]);
    });

    test('a command the server cannot find opens nothing', () async {
      await atHome();

      await tap({'type': 'command', 'id': 'missing'});

      expect(opened, isEmpty);
    });

    test('a payload with no known target opens nothing', () async {
      await atHome();

      await tap({'type': 'promotion', 'id': '1'});

      expect(opened, isEmpty);
    });

    test('the notification that launched the app waits for home', () async {
      messaging.launchMessage = const PushMessage(
        data: {'type': 'alert', 'id': '55'},
      );
      final push = start();
      await pumpEventQueue();
      expect(opened, isEmpty);

      auth.applySession(managerSession());
      await push.homeOpened();

      expect(opened, [(AppRoutes.alertDetails, '55')]);
    });
  });

  test('a message that arrives with the app open shows a banner', () async {
    start();
    auth.applySession(managerSession());
    await pumpEventQueue();

    messaging.foreground.add(const PushMessage(title: 'تنبيه', body: 'سرعة'));
    await pumpEventQueue();

    expect(banners.single.title, 'تنبيه');
  });
}
