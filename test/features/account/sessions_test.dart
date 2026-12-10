import 'package:dio/dio.dart';
import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/core/network/interceptors/auth_interceptor.dart';
import 'package:fleet_platform_mobile/core/storage/token_storage.dart';
import 'package:fleet_platform_mobile/features/account/data/session_repository_impl.dart';
import 'package:fleet_platform_mobile/features/account/domain/sessions.dart';
import 'package:fleet_platform_mobile/features/account/presentation/account_controllers.dart';
import 'package:fleet_platform_mobile/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:fleet_platform_mobile/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../../support/app_harness.dart';
import '../../support/fake_http_adapter.dart';
import '../../support/test_api.dart';

Map<String, Object?> _row(
  String id,
  String user, {
  bool current = false,
  bool connected = false,
  String lastActivity = '2026-11-11T09:30:00.123456789Z',
}) => {
  'sessionId': id,
  'userId': user,
  'firstName': 'x',
  'current': current,
  'connected': connected,
  'startedAt': '2026-11-11T08:00:00Z',
  'lastActivityAt': lastActivity,
  'expiresAt': '2026-11-18T08:00:00Z',
};

void main() {
  group('sessions data', () {
    test(
      'only the account\'s own rows, this device first; nanoseconds are read',
      () async {
        final adapter = FakeHttpAdapter((options, index) {
          expect(options.path, endsWith('/authentication/api/v1/sessions'));
          expect(options.queryParameters['page'], 0);
          return jsonResponse(200, {
            'content': [
              _row('s-other', 'u1', connected: true),
              _row('s-someone', 'u2'),
              _row('s-here', 'u1', current: true),
            ],
            'page': 0,
            'size': 100,
            'totalElements': 3,
            'totalPages': 1,
          });
        });
        final repository = SessionRepositoryImpl(api: apiFor(adapter));

        final own = await repository.ownSessions('u1');

        expect(own.map((s) => s.sessionId), ['s-here', 's-other']);
        expect(own.first.current, isTrue);
        expect(own.last.connected, isTrue);
        expect(
          own.last.lastActivityAt,
          DateTime.utc(2026, 11, 11, 9, 30, 0, 123, 456),
        );
      },
    );

    test(
      'a company account is refused with 403: thrown as forbidden',
      () async {
        final adapter = FakeHttpAdapter(
          (options, index) => jsonResponse(403, {
            'ErrorCode': 'UA200',
            'Message': 'UnAuthorized',
          }),
        );
        final repository = SessionRepositoryImpl(api: apiFor(adapter));

        await expectLater(
          repository.ownSessions('u1'),
          throwsA(
            isA<AppFailure>().having(
              (f) => f.kind,
              'kind',
              FailureKind.forbidden,
            ),
          ),
        );
      },
    );

    test('ending: DELETE with both ids, never replayed; already gone counts as ended', () async {
      RequestOptions? seen;
      final adapter = FakeHttpAdapter((options, index) {
        seen = options;
        return jsonResponse(404, {
          'ErrorCode': 'SESSION_NOT_FOUND',
          'Message': 'gone',
        });
      });
      final repository = SessionRepositoryImpl(api: apiFor(adapter));

      await repository.endSession(userId: 'u1', sessionId: 's-other');

      expect(seen!.method, 'DELETE');
      expect(
        seen!.path,
        endsWith('/authentication/api/v1/sessions/u1/s-other'),
      );
      expect(seen!.extra[AuthInterceptor.noAutoRetryKey], isTrue);
    });

    test(
      'sign out everywhere keeps the tokens when the server did not confirm',
      () async {
        final adapter = FakeHttpAdapter(
          (options, index) =>
              jsonResponse(503, {'ErrorCode': 'COMMON-014', 'Message': 'down'}),
        );
        final tokens = InMemoryTokenStorage();
        await tokens.save(
          const AuthTokens(accessToken: 'a', refreshToken: 'r'),
        );
        final repository = AuthRepositoryImpl(
          remote: AuthRemoteDataSource(apiFor(adapter, tokens: tokens)),
          tokens: tokens,
        );

        await expectLater(
          repository.signOutEverywhere(),
          throwsA(isA<AppFailure>()),
        );
        expect((await tokens.read())?.accessToken, 'a');
        expect(adapter.requestsTo('/auth/logout'), hasLength(1));
      },
    );
  });

  group('M26 sessions on screen', () {
    late AppHarness harness;

    setUp(() {
      harness = AppHarness()..home = FakeHomeRepository(designSnapshot);
      harness.register();
      harness.signIn(managerSession());
    });

    Future<void> openSecurity(WidgetTester tester) async {
      AppHarness.phoneScreen(tester);
      await tester.pumpWidget(harness.app(route: routes.home));
      await tester.pumpAndSettle();
      Get.toNamed<void>('/settings/security');
      await tester.pumpAndSettle();
    }

    final now = DateTime.now().toUtc();
    AccountSession session(String id, {bool current = false}) => AccountSession(
      sessionId: id,
      userId: 'u1',
      current: current,
      connected: !current,
      startedAt: now.subtract(const Duration(hours: 2)),
      lastActivityAt: now.subtract(const Duration(minutes: 5)),
    );

    testWidgets('this device has no «end»; another one ends after confirming', (
      tester,
    ) async {
      harness.sessions.sessions = [
        session('s-here', current: true),
        session('s-other'),
      ];
      await openSecurity(tester);

      await tester.ensureVisible(find.byKey(const Key('sessions.row.s-here')));
      expect(find.text('هذا الجهاز'), findsOneWidget);
      expect(find.text('الحالي'), findsOneWidget);
      expect(find.byKey(const Key('sessions.end.s-here')), findsNothing);
      expect(find.text('جهاز غير معروف'), findsOneWidget);
      expect(find.textContaining('آخر نشاط: منذ 5 د'), findsWidgets);

      await tester.ensureVisible(find.byKey(const Key('sessions.end.s-other')));
      await tester.tap(find.byKey(const Key('sessions.end.s-other')));
      await tester.pumpAndSettle();
      expect(find.text('هل تريد إنهاء هذه الجلسة؟'), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm.no')));
      await tester.pumpAndSettle();
      expect(harness.sessions.ended, isEmpty);

      await tester.tap(find.byKey(const Key('sessions.end.s-other')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm.yes')));
      await tester.pumpAndSettle();

      expect(harness.sessions.ended.single, (
        userId: 'u1',
        sessionId: 's-other',
      ));
      expect(find.byKey(const Key('sessions.row.s-other')), findsNothing);

      await AppHarness.dispose(tester);
    });

    testWidgets('a company account: the server gives no list, so this device is shown as the one session, '
        'and signing out everywhere still works', (tester) async {
      harness.sessions.listFailure = const AppFailure(
        kind: FailureKind.forbidden,
        message: 'no',
        statusCode: 403,
        code: 'UA200',
      );
      await openSecurity(tester);

      await tester.ensureVisible(
        find.byKey(const Key('sessions.thisDeviceOnly')),
      );
      expect(find.byKey(const Key('sessions.thisDeviceOnly')), findsOneWidget);
      // The only row is this device's: marked current, with no button to end it.
      expect(
        find.byKey(
          const Key('sessions.row.${SessionsController.thisDeviceId}'),
        ),
        findsOneWidget,
      );
      expect(find.text('الحالي'), findsOneWidget);
      expect(
        find.byKey(
          const Key('sessions.end.${SessionsController.thisDeviceId}'),
        ),
        findsNothing,
      );
      expect(find.byKey(const Key('sessions.everywhere')), findsOneWidget);

      await AppHarness.dispose(tester);
    });

    testWidgets(
      'sign out everywhere: confirm, the server ends every session, back to sign-in',
      (tester) async {
        await openSecurity(tester);
        await tester.ensureVisible(
          find.byKey(const Key('sessions.everywhere')),
        );
        await tester.tap(find.byKey(const Key('sessions.everywhere')));
        await tester.pumpAndSettle();
        expect(find.text('الخروج من كل الأجهزة؟'), findsOneWidget);

        await tester.tap(find.byKey(const Key('confirm.yes')));
        await tester.pumpAndSettle();

        expect(harness.authRepository.signOutEverywhereCalls, 1);
        expect(harness.authRepository.signOutCalls, 0);
        expect(currentRoute(), '/login');
        expect(harness.auth.isAuthenticated, isFalse);

        await AppHarness.dispose(tester);
      },
    );

    testWidgets(
      'no confirmation from the server: still signed in, and told so',
      (tester) async {
        harness.authRepository.signOutEverywhereFailure = const AppFailure(
          kind: FailureKind.serviceUnavailable,
          message: 'down',
          statusCode: 503,
        );
        await openSecurity(tester);
        await tester.ensureVisible(
          find.byKey(const Key('sessions.everywhere')),
        );
        await tester.tap(find.byKey(const Key('sessions.everywhere')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('confirm.yes')));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'لم نتلقَّ تأكيداً من الخادم، لذلك لم تُنهَ الجلسات. حاول مرة أخرى.',
          ),
          findsOneWidget,
        );
        expect(currentRoute(), '/settings/security');
        expect(harness.auth.isAuthenticated, isTrue);

        await AppHarness.dispose(tester);
      },
    );

    testWidgets('offline: nothing is sent', (tester) async {
      await openSecurity(tester);
      harness.online = false;
      await tester.ensureVisible(find.byKey(const Key('sessions.everywhere')));
      await tester.tap(find.byKey(const Key('sessions.everywhere')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm.yes')));
      await tester.pumpAndSettle();

      expect(find.text('تتطلب هذه العملية اتصالاً بالإنترنت.'), findsOneWidget);
      expect(harness.authRepository.signOutEverywhereCalls, 0);

      await AppHarness.dispose(tester);
    });
  });
}
