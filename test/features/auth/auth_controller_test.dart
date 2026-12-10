import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/core/session/session_events.dart';
import 'package:fleet_platform_mobile/features/auth/domain/entities/auth_session.dart';
import 'package:fleet_platform_mobile/features/auth/domain/entities/mobile_access.dart';
import 'package:fleet_platform_mobile/features/auth/presentation/controllers/auth_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../../support/fake_auth_repository.dart';

AuthSession _session({
  Set<String> roles = const {},
  String? userType = 'TENANT',
  bool activationRequired = false,
}) {
  return AuthSession(
    user: AppUser(id: 'u1', companyId: '7', userType: userType, roles: roles),
    activationRequired: activationRequired,
  );
}

void main() {
  group('MobileAccess', () {
    test('company admins and fleet managers may use the app', () {
      expect(MobileAccess.check(_session(roles: {'COMPANY_ADMIN'})), isNull);
      expect(MobileAccess.check(_session(roles: {'FLEET_MANAGER'})), isNull);
    });

    test('a role from a grant counts too', () {
      final session = AuthSession(
        user: const AppUser(
          id: 'u1',
          userType: 'TENANT',
          grants: [AccessGrant(role: 'FLEET_MANAGER', scopeType: 'FLEET')],
        ),
      );
      expect(MobileAccess.check(session), isNull);
    });

    test('monitoring, accounting and audit roles are turned away', () {
      for (final role in ['MONITORING_AGENT', 'ACCOUNTANT', 'READ_ONLY']) {
        expect(
          MobileAccess.check(_session(roles: {role})),
          MobileAccessIssue.roleNotAllowed,
        );
      }
    });

    test('an unassigned account has no company yet', () {
      expect(
        MobileAccess.check(_session(userType: 'UNASSIGNED')),
        MobileAccessIssue.noCompany,
      );
    });

    test('an account that still needs activation is reported as such', () {
      expect(
        MobileAccess.check(_session(activationRequired: true)),
        MobileAccessIssue.activationRequired,
      );
    });
  });

  group('AuthController', () {
    late FakeAuthRepository repository;
    late SessionEvents events;
    late AuthController controller;

    setUp(() {
      Get.testMode = true;
      repository = FakeAuthRepository();
      events = SessionEvents();
      controller = AuthController(repository: repository, sessionEvents: events)
        ..onInit();
    });

    tearDown(() async {
      controller.onClose();
      await events.dispose();
    });

    test('a fleet manager signs in', () async {
      repository.nextSession = _session(roles: {'FLEET_MANAGER'});

      final ok = await controller.signIn(
        identifier: 'a@b.c',
        password: 'secret',
        rememberMe: false,
      );

      expect(ok, SignInStep.signedIn);
      expect(controller.status.value, AuthStatus.authenticated);
      expect(repository.lastRememberMe, isFalse);
    });

    test(
      'a role the app is not for is signed out again and reported',
      () async {
        repository.nextSession = _session(roles: {'MONITORING_AGENT'});

        final ok = await controller.signIn(
          identifier: 'a@b.c',
          password: 'secret',
        );

        expect(ok, SignInStep.failed);
        expect(controller.status.value, AuthStatus.unauthenticated);
        expect(controller.accessIssue.value, MobileAccessIssue.roleNotAllowed);
        expect(repository.signOutCalls, 1);
      },
    );

    test('wrong credentials stay a failure, not an access issue', () async {
      repository.nextFailure = const AppFailure(
        kind: FailureKind.unauthorized,
        message: 'bad',
        code: 'AUTH-001',
      );

      final ok = await controller.signIn(identifier: 'a@b.c', password: 'x');

      expect(ok, SignInStep.failed);
      expect(controller.failure.value?.code, 'AUTH-001');
      expect(controller.accessIssue.value, isNull);
    });

    test(
      'a session end from the network layer signs out with its reason',
      () async {
        repository.nextSession = _session(roles: {'COMPANY_ADMIN'});
        await controller.signIn(identifier: 'a@b.c', password: 'secret');

        events.notifyEnded(SessionEndReason.revoked);
        await Future<void>.delayed(Duration.zero);

        expect(controller.status.value, AuthStatus.unauthenticated);
        expect(controller.endReason.value, SessionEndReason.revoked);
      },
    );
  });
}
