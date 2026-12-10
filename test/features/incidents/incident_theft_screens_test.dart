import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/features/theft/domain/theft.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../../support/app_harness.dart';

void main() {
  late AppHarness harness;

  setUp(() {
    harness = AppHarness()..home = FakeHomeRepository(designSnapshot);
    harness.register();
    harness.signIn(managerSession());
  });

  Future<void> start(WidgetTester tester) async {
    AppHarness.phoneScreen(tester);
    await tester.pumpWidget(harness.app(route: routes.home));
    await tester.pumpAndSettle();
  }

  group('M17 / M18 incidents', () {
    testWidgets(
      'open incidents first (theft on top), then the recent closed ones; tabs filter',
      (tester) async {
        await start(tester);
        Get.toNamed<void>('/incidents');
        await tester.pumpAndSettle();

        final theft = tester.getTopLeft(find.byKey(const Key('incident-91')));
        final other = tester.getTopLeft(find.byKey(const Key('incident-92')));
        final closed = tester.getTopLeft(find.byKey(const Key('incident-80')));
        expect(theft.dy, lessThan(other.dy));
        expect(other.dy, lessThan(closed.dy));
        expect(find.text('سرقة'), findsOneWidget);
        expect(
          find.text('قيد المعالجة'),
          findsOneWidget,
          reason: 'a claimed incident reads «in progress» for the customer',
        );
        expect(find.text('مغلق · استرجاع'), findsOneWidget);

        await tester.tap(find.text('مغلقة'));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('incident-80')), findsOneWidget);
        expect(find.byKey(const Key('incident-92')), findsNothing);

        await AppHarness.dispose(tester);
      },
    );

    testWidgets('M18 shows the customer events only: never an internal note', (
      tester,
    ) async {
      await start(tester);
      Get.toNamed<void>('/incidents');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('incident-92')));
      await tester.pumpAndSettle();

      expect(currentRoute(), '/incident');
      expect(find.text('INC-2026-0416'), findsOneWidget);
      expect(find.text('دخول منطقة ممنوعة'), findsWidgets);
      expect(find.text('مركز المراقبة'), findsOneWidget);
      expect(find.text('تم فتح الحادث'), findsOneWidget);
      expect(find.text('استلمه مركز المراقبة'), findsOneWidget);
      expect(find.textContaining('internal'), findsNothing);
      expect(find.textContaining('المراسلة مع مركز المراقبة'), findsOneWidget);
      expect(find.byKey(const Key('incident.call')), findsOneWidget);

      await AppHarness.dispose(tester);
    });

    testWidgets(
      'an open theft opens the theft screen; a 404 is not available',
      (tester) async {
        harness.theft.states['2'] = TheftState(
          vehicleId: '2',
          canCancel: true,
          active: TheftActive(
            since: DateTime.now().toUtc().subtract(const Duration(minutes: 37)),
            incidentId: '91',
            incidentNumber: 'INC-2026-0415',
          ),
        );
        await start(tester);
        Get.toNamed<void>('/incidents');
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('incident-91')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(currentRoute(), '/theft');
        expect(find.text('مبلّغ عن سرقتها منذ 37 دقيقة'), findsOneWidget);
        expect(find.text('الحادث INC-2026-0415'), findsOneWidget);

        Get.toNamed<void>('/incident', arguments: 'missing');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('الحادث غير متاح'), findsOneWidget);

        await AppHarness.dispose(tester);
      },
    );
  });

  group('S04 / M19 / S05 theft mode', () {
    Future<void> openDetails(WidgetTester tester, String vehicleId) async {
      await start(tester);
      Get.toNamed<void>('/vehicle', arguments: vehicleId);
      await tester.pumpAndSettle();
    }

    testWidgets(
      'three steps, a wrong password counts down, the right one turns it on and opens M19',
      (tester) async {
        harness.incidents.incidents = [];
        await openDetails(tester, '1');

        await tester.tap(find.byKey(const Key('details.theft')));
        await tester.pumpAndSettle();
        expect(find.text('الخطوة 1 من 3 · 668-2093'), findsOneWidget);

        await tester.tap(find.byKey(const Key('theft.reason.other')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('theft.next')));
        await tester.pump();
        expect(find.text('أدخل 10 أحرف على الأقل.'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('theft.details')),
          'the truck left the depot at night',
        );
        await tester.tap(find.byKey(const Key('theft.next')));
        await tester.pump();
        expect(find.text('الخطوة 2 من 3 · 668-2093'), findsOneWidget);
        await tester.tap(find.byKey(const Key('theft.next')));
        await tester.pump();

        await tester.enterText(find.byKey(const Key('theft.password')), 'nope');
        await tester.tap(find.byKey(const Key('theft.activate')));
        await tester.pumpAndSettle();
        expect(
          find.text('كلمة المرور غير صحيحة. تبقّت لك محاولتان.'),
          findsOneWidget,
        );
        expect(harness.theft.activateCalls, 0);

        await tester.enterText(
          find.byKey(const Key('theft.password')),
          'secret',
        );
        await tester.tap(find.byKey(const Key('theft.activate')));
        await tester.pumpAndSettle();

        expect(harness.theft.operations.last, 'theft.activate:1');
        expect(harness.theft.activateCalls, 1);
        expect(harness.theft.lastActivation?.reason, TheftReason.other);
        expect(harness.theft.lastActivation?.token, 'one-time');
        expect(harness.theft.lastActivation?.link, isNull);
        expect(
          find.text('وضع السرقة مفعّل. بدأ مركز المراقبة بمتابعة المركبة.'),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('theft.done')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(currentRoute(), '/theft');

        await AppHarness.dispose(tester);
      },
    );

    testWidgets(
      'after an uncertain answer the state is read first and nothing is sent twice',
      (tester) async {
        harness.incidents.incidents = [];
        harness.theft.activateFailure = const AppFailure(
          kind: FailureKind.timeout,
          message: 'timeout',
          uncertain: true,
        );
        await openDetails(tester, '1');
        await tester.tap(find.byKey(const Key('details.theft')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('theft.next')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('theft.next')));
        await tester.pump();
        await tester.enterText(
          find.byKey(const Key('theft.password')),
          'secret',
        );
        await tester.tap(find.byKey(const Key('theft.activate')));
        await tester.pumpAndSettle();

        expect(find.textContaining('تأكيداً نهائياً'), findsOneWidget);
        expect(harness.theft.activateCalls, 1);

        // The request had gone through on the server.
        harness.theft.states['1'] = TheftState(
          vehicleId: '1',
          canCancel: true,
          active: TheftActive(since: DateTime.now().toUtc(), incidentId: '91'),
        );
        await tester.enterText(
          find.byKey(const Key('theft.password')),
          'secret',
        );
        await tester.tap(find.byKey(const Key('theft.activate')));
        await tester.pumpAndSettle();

        expect(harness.theft.activateCalls, 1, reason: 'never sent twice');
        expect(find.byKey(const Key('theft.done')), findsOneWidget);

        await AppHarness.dispose(tester);
      },
    );

    testWidgets('M19 ends theft mode through S05 with the password', (
      tester,
    ) async {
      harness.theft.states['2'] = TheftState(
        vehicleId: '2',
        canCancel: true,
        active: TheftActive(
          since: DateTime.now().toUtc().subtract(const Duration(hours: 2)),
          incidentId: '91',
          incidentNumber: 'INC-2026-0415',
        ),
      );
      await start(tester);
      Get.toNamed<void>('/theft', arguments: '2');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('مبلّغ عن سرقتها منذ ساعتين'), findsOneWidget);

      await tester.tap(find.byKey(const Key('theft.cancel')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('theft.cancel.password')),
        'wrong',
      );
      await tester.tap(find.byKey(const Key('theft.cancel.submit')));
      await tester.pumpAndSettle();
      expect(
        find.text('كلمة المرور غير صحيحة. تبقّت لك محاولتان.'),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const Key('theft.cancel.password')),
        'secret',
      );
      await tester.tap(find.byKey(const Key('theft.cancel.submit')));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'تم إلغاء وضع السرقة. لا يزال الحادث قيد متابعة مركز المراقبة.',
        ),
        findsOneWidget,
      );
      expect(harness.theft.lastCancelReason, TheftEndReason.recovered);

      await tester.tap(find.byKey(const Key('theft.cancel.close')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('انتهى وضع السرقة.'), findsOneWidget);

      await AppHarness.dispose(tester);
    });

    testWidgets('no permission: the sensitive section is hidden', (
      tester,
    ) async {
      harness.incidents.incidents = [];
      harness.theft.states['1'] = const TheftState(vehicleId: '1');
      await openDetails(tester, '1');

      expect(find.byKey(const Key('details.theft')), findsNothing);

      await AppHarness.dispose(tester);
    });
  });
}
