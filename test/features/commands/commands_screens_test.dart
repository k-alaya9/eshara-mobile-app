import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/core/security/permissions.dart';
import 'package:fleet_platform_mobile/core/widgets/app_widgets.dart';
import 'package:fleet_platform_mobile/features/commands/data/datasources/command_remote_data_source.dart';
import 'package:fleet_platform_mobile/features/commands/data/repositories/command_repository_impl.dart';
import 'package:fleet_platform_mobile/features/commands/domain/entities/vehicle_command.dart';
import 'package:fleet_platform_mobile/features/commands/presentation/vehicle_commands/commands_controllers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../../support/app_harness.dart';
import '../../support/fake_commands.dart';
import '../../support/fake_http_adapter.dart';
import '../../support/test_api.dart';

const _requester = {Permissions.commandRead, Permissions.commandCreate};

void main() {
  group('the catalogue on the phone', () {
    test('switched-off, technician and (for a company user) sensitive types are not offered', () {
      final offered = commandOptions(
        demoCommandTypes(),
        sensitiveAllowed: false,
      ).map((t) => t.code);
      expect(offered, ['REQUEST_LOCATION', 'DOOR_LOCK']);

      final withSensitive = commandOptions(
        demoCommandTypes(),
        sensitiveAllowed: true,
      ).map((t) => t.code);
      expect(withSensitive, contains('ENGINE_STOP'));
      expect(withSensitive, isNot(contains('REBOOT_DEVICE')));
    });

    test('the password is asked for a sensitive type, a flagged one and a door lock', () {
      final types = {for (final t in demoCommandTypes()) t.code: t};
      expect(needsReauth(types['REQUEST_LOCATION']!), isFalse);
      expect(needsReauth(types['DOOR_LOCK']!), isTrue);
      expect(needsReauth(types['ENGINE_STOP']!), isTrue);
      expect(
        needsReauth(
          const CommandType(code: 'HORN', requiresReauthentication: true),
        ),
        isTrue,
      );
      expect(needsReason(types['REQUEST_LOCATION']!), isFalse);
      expect(oppositeOf('DOOR_LOCK'), 'DOOR_UNLOCK');
      expect(oppositeOf('ENGINE_STOP'), 'ENGINE_RESUME');
      expect(oppositeOf('REQUEST_LOCATION'), isNull);
    });

    test('the request carries its key and the one-time token, and leaves out an empty reason', () async {
      RequestOptions? seen;
      final adapter = FakeHttpAdapter((options, index) {
        seen = options;
        return jsonResponse(202, {
          'id': 'c1',
          'vehicleId': '7',
          'commandType': 'DOOR_LOCK',
          'status': 'QUEUED',
        });
      });
      final repository = CommandRepositoryImpl(
        remote: CommandRemoteDataSource(apiFor(adapter)),
      );

      await repository.submitCommand(
        '7',
        idempotencyKey: 'key-1',
        request: const CommandRequest(
          commandType: 'DOOR_LOCK',
          reason: '',
          reauthToken: 'one-time',
        ),
      );

      expect(seen!.headers['Idempotency-Key'], 'key-1');
      expect(seen!.headers['X-Reauth-Token'], 'one-time');
      final body = seen!.data is String
          ? jsonDecode(seen!.data as String) as Map<String, dynamic>
          : seen!.data as Map<String, dynamic>;
      expect(body['commandType'], 'DOOR_LOCK');
      expect(body.containsKey('reason'), isFalse);
    });
  });

  group('M20 / S06 vehicle commands', () {
    late AppHarness harness;

    void setUpHarness({Set<String> permissions = _requester}) {
      harness = AppHarness()..home = FakeHomeRepository(designSnapshot);
      harness.register();
      harness.signIn(managerSession(permissions: permissions));
    }

    Future<void> openCommands(WidgetTester tester) async {
      AppHarness.phoneScreen(tester);
      await tester.pumpWidget(harness.app(route: routes.home));
      await tester.pumpAndSettle();
      Get.toNamed<void>('/commands', arguments: '1');
      await tester.pumpAndSettle();
    }

    Future<void> openSheet(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('commands.request')));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'the open request on top with «waiting for the stop», the earlier ones below, details on tap, followed by polling',
      (tester) async {
        setUpHarness();
        harness.commands.commands = [
          demoCommand(
            id: 'open',
            type: 'ENGINE_STOP',
            status: 'QUEUED',
            age: const Duration(minutes: 2),
            safetyCritical: true,
          ),
          demoCommand(
            id: 'done',
            resultCode: 'OK',
            resultDetail: 'location sent',
            age: const Duration(days: 1),
          ),
          demoCommand(
            id: 'refused',
            type: 'DOOR_LOCK',
            status: 'REJECTED',
            age: const Duration(days: 2),
          ),
        ];
        await openCommands(tester);

        expect(find.text('أوامر المركبة'), findsOneWidget);
        expect(find.text('الطلب الحالي'), findsOneWidget);
        expect(find.text('الطلبات السابقة'), findsOneWidget);
        final open = tester.getTopLeft(
          find.byKey(const Key('commands.row.open')),
        );
        final done = tester.getTopLeft(
          find.byKey(const Key('commands.row.done')),
        );
        expect(open.dy, lessThan(done.dy));
        expect(find.text('إيقاف المحرك'), findsOneWidget);
        expect(find.text('في قائمة الانتظار'), findsOneWidget);
        expect(find.text('مرفوض'), findsOneWidget);
        expect(
          find.text('بانتظار توقف المركبة (54 كم/س)'),
          findsOneWidget,
          reason: 'a safety-critical command waits while the vehicle moves',
        );

        await tester.tap(find.byKey(const Key('commands.row.done')));
        await tester.pumpAndSettle();
        expect(find.text('OK · location sent'), findsOneWidget);
        await tester.tap(find.text('رجوع').last);
        await tester.pumpAndSettle();

        harness.commands.nextStatus['open'] = 'COMPLETED';
        await tester.pump(const Duration(seconds: 6));
        await tester.pump();
        expect(harness.commands.getCalls, greaterThan(0));
        expect(find.text('الطلب الحالي'), findsNothing);
        expect(find.text('تم التنفيذ'), findsNWidgets(2));

        await AppHarness.dispose(tester);
      },
    );

    testWidgets(
      'a location request is sent from the first step, without a reason or a password',
      (tester) async {
        setUpHarness();
        await openCommands(tester);
        expect(find.text('لا توجد أوامر'), findsOneWidget);

        await openSheet(tester);
        expect(find.text('اختر الأمر'), findsOneWidget);
        expect(
          find.byKey(const Key('command.option.REQUEST_LOCATION')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('command.option.DOOR_LOCK')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('command.option.ENGINE_STOP')),
          findsNothing,
          reason: 'no company role may request a sensitive command',
        );
        expect(
          find.byKey(const Key('command.option.REBOOT_DEVICE')),
          findsNothing,
        );
        expect(find.byKey(const Key('command.option.BUZZER_ON')), findsNothing);

        await tester.tap(
          find.byKey(const Key('command.option.REQUEST_LOCATION')),
        );
        await tester.pump();
        expect(find.text('لـ 668-2093'), findsOneWidget);
        expect(find.text('إرسال الطلب'), findsOneWidget);
        await tester.tap(find.byKey(const Key('command.next')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('command.sent')), findsOneWidget);
        final sent = harness.commands.submissions.single;
        expect(sent.vehicleId, '1');
        expect(sent.request.commandType, 'REQUEST_LOCATION');
        expect(sent.request.reason, isEmpty);
        expect(sent.request.reauthToken, isNull);
        expect(harness.theft.operations, isEmpty);

        await tester.tap(find.byKey(const Key('command.done')));
        await tester.pumpAndSettle();
        expect(find.text('الطلب الحالي'), findsOneWidget);
        expect(find.text('طلب موقع'), findsOneWidget);

        await AppHarness.dispose(tester);
      },
    );

    testWidgets(
      'a door lock takes a reason and the password; a wrong one counts down; the token goes with the request',
      (tester) async {
        setUpHarness();
        await openCommands(tester);
        await openSheet(tester);

        await tester.tap(find.byKey(const Key('command.option.DOOR_LOCK')));
        await tester.pump();
        expect(find.text('الخطوة 1 من 3 · 668-2093'), findsOneWidget);
        await tester.tap(find.byKey(const Key('command.next')));
        await tester.pump();
        expect(find.text('الخطوة 2 من 3 · 668-2093'), findsOneWidget);
        expect(find.text('54 كم/س'), findsOneWidget);
        expect(find.text('فوراً'), findsOneWidget);

        await tester.tap(find.byKey(const Key('command.next')));
        await tester.pump();
        expect(
          find.text('يجب أن يتراوح طول السبب بين 10 و500 حرف'),
          findsOneWidget,
        );
        await tester.enterText(
          find.byKey(const Key('command.reason')),
          'the driver left the van open',
        );
        await tester.tap(find.byKey(const Key('command.next')));
        await tester.pump();
        expect(find.text('الخطوة 3 من 3 · 668-2093'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('command.password')),
          'nope',
        );
        await tester.tap(find.byKey(const Key('command.next')));
        await tester.pumpAndSettle();
        expect(
          find.text('كلمة المرور غير صحيحة. تبقّت لك 4 محاولات.'),
          findsOneWidget,
        );
        expect(harness.commands.submissions, isEmpty);

        await tester.enterText(
          find.byKey(const Key('command.password')),
          'secret',
        );
        await tester.tap(find.byKey(const Key('command.next')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('command.sent')), findsOneWidget);
        expect(harness.theft.operations.last, 'command:DOOR_LOCK:1');
        final sent = harness.commands.submissions.single;
        expect(sent.request.reauthToken, 'one-time');
        expect(sent.request.reason, 'the driver left the van open');

        await AppHarness.dispose(tester);
      },
    );

    testWidgets(
      'an uncertain answer is never resent on its own: «resend» reuses the same key',
      (tester) async {
        setUpHarness();
        harness.commands.submitFailures.add(
          const AppFailure(
            kind: FailureKind.timeout,
            message: 'timeout',
            uncertain: true,
          ),
        );
        await openCommands(tester);
        await openSheet(tester);
        await tester.tap(
          find.byKey(const Key('command.option.REQUEST_LOCATION')),
        );
        await tester.pump();
        await tester.tap(find.byKey(const Key('command.next')));
        await tester.pumpAndSettle();

        expect(find.textContaining('تأكيداً نهائياً'), findsOneWidget);
        expect(harness.commands.submissions, hasLength(1));
        await tester.pump(const Duration(seconds: 30));
        expect(
          harness.commands.submissions,
          hasLength(1),
          reason: 'nothing is sent again without the user',
        );

        await tester.tap(find.byKey(const Key('command.resend')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('command.sent')), findsOneWidget);
        expect(harness.commands.submissions, hasLength(2));
        expect(
          harness.commands.submissions[1].key,
          harness.commands.submissions[0].key,
        );

        await AppHarness.dispose(tester);
      },
    );

    testWidgets(
      'an open opposite request blocks the command; a refusal by policy is explained',
      (tester) async {
        setUpHarness();
        harness.commands.commands = [
          demoCommand(
            id: 'unlock',
            type: 'DOOR_UNLOCK',
            status: 'PENDING_APPROVAL',
            age: const Duration(minutes: 1),
          ),
        ];
        harness.commands.submitFailures.add(
          const AppFailure(
            kind: FailureKind.forbidden,
            message: 'policy',
            statusCode: 403,
          ),
        );
        await openCommands(tester);
        await openSheet(tester);

        expect(find.text('يوجد طلب قيد المتابعة'), findsOneWidget);
        await tester.tap(find.byKey(const Key('command.option.DOOR_LOCK')));
        await tester.pump();
        expect(
          tester
              .widget<PrimaryButton>(find.byKey(const Key('command.next')))
              .onPressed,
          isNull,
        );

        await tester.tap(
          find.byKey(const Key('command.option.REQUEST_LOCATION')),
        );
        await tester.pump();
        await tester.tap(find.byKey(const Key('command.next')));
        await tester.pumpAndSettle();
        expect(
          find.text('لا تسمح سياسة الشركة أو صلاحياتك بتنفيذ هذا الأمر.'),
          findsOneWidget,
        );

        await AppHarness.dispose(tester);
      },
    );

    testWidgets('offline: the list is kept and no command can be requested', (
      tester,
    ) async {
      setUpHarness();
      harness.commands.commands = [demoCommand(id: 'done')];
      await openCommands(tester);
      harness.online = false;
      harness.commands.listFailure = const AppFailure(
        kind: FailureKind.network,
        message: 'offline',
      );
      await Get.find<VehicleCommandsController>().load();
      await tester.pump();

      expect(find.byKey(const Key('commands.row.done')), findsOneWidget);
      expect(find.textContaining('لا يوجد اتصال'), findsOneWidget);
      expect(
        tester
            .widget<PrimaryButton>(find.byKey(const Key('commands.request')))
            .onPressed,
        isNull,
      );

      await AppHarness.dispose(tester);
    });

    testWidgets(
      'M10 links to the commands with COMMAND_READ; without COMMAND_CREATE there is no request',
      (tester) async {
        setUpHarness(permissions: {Permissions.commandRead});
        AppHarness.phoneScreen(tester);
        await tester.pumpWidget(harness.app(route: routes.home));
        await tester.pumpAndSettle();
        Get.toNamed<void>('/vehicle', arguments: '1');
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byKey(const Key('details.commands')));
        await tester.tap(find.byKey(const Key('details.commands')));
        await tester.pumpAndSettle();
        expect(currentRoute(), '/commands');
        expect(find.byKey(const Key('commands.request')), findsNothing);

        await AppHarness.dispose(tester);
      },
    );

    testWidgets('M10 has no commands entry without COMMAND_READ', (
      tester,
    ) async {
      setUpHarness(permissions: const {});
      AppHarness.phoneScreen(tester);
      await tester.pumpWidget(harness.app(route: routes.home));
      await tester.pumpAndSettle();
      Get.toNamed<void>('/vehicle', arguments: '1');
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('details.commands')), findsNothing);

      await AppHarness.dispose(tester);
    });
  });
}
