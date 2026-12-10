import 'package:dio/dio.dart';
import 'package:fleet_platform_mobile/app/app_routes.dart';
import 'package:fleet_platform_mobile/core/network/api_client.dart';
import 'package:fleet_platform_mobile/core/state/view_status.dart';
import 'package:fleet_platform_mobile/features/notifications/data/repositories/notification_repository_impl.dart';
import 'package:fleet_platform_mobile/features/notifications/domain/entities/app_notification.dart';
import 'package:fleet_platform_mobile/features/notifications/presentation/controllers/notification_controller.dart';
import 'package:fleet_platform_mobile/features/notifications/presentation/pages/notifications_page.dart';
import 'package:fleet_platform_mobile/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../../support/fake_notifications.dart';

class _Api implements ApiClient {
  _Api(this.answer);

  final Object? answer;
  final List<(String, String, Map<String, Object?>?)> calls = [];

  @override
  Future<Object?> get(
    String path, {
    Map<String, Object?>? query,
    CancelToken? cancelToken,
    Map<String, String>? headers,
  }) async {
    calls.add(('GET', path, query));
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
    calls.add(('POST', path, null));
    return answer;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

AppNotification _n(
  String id, {
  bool read = false,
  NotificationTargetType type = NotificationTargetType.alert,
}) => AppNotification(
  id: id,
  title: 'Title $id',
  body: 'Body $id',
  occurredAt: DateTime.utc(2026, 11, 26, 8),
  route: NotificationRoute(type: type, targetId: 'r$id'),
  read: read,
);

void main() {
  group('the notification centre contract', () {
    test('reads a page of /me/notifications with its unread count', () async {
      final api = _Api({
        'content': [
          {
            'id': 7,
            'type': 'incident',
            'recordId': '41',
            'textKey': 'INCIDENT_OPENED',
            'title': 'بلاغ جديد',
            'body': 'سرقة محتملة',
            'severity': 'HIGH',
            'critical': true,
            'createdAt': '2026-11-26T08:00:00Z',
            'readAt': null,
            'read': false,
          },
        ],
        'page': 0,
        'size': 20,
        'totalElements': 1,
        'totalPages': 1,
        'unread': 3,
      });
      final page = await NotificationRepositoryImpl(api)
          .inbox(unreadOnly: true);

      expect(api.calls.single.$2, '/notifications/api/v1/me/notifications');
      expect(api.calls.single.$3, containsPair('unread', true));
      expect(page.unread, 3);
      final n = page.items.single;
      expect(n.id, '7');
      expect(n.title, 'بلاغ جديد');
      expect(n.route.type, NotificationTargetType.incident);
      expect(n.route.targetId, '41');
      expect(n.critical, isTrue);
      expect(n.read, isFalse);
    });

    test('marks one and all read on their own paths', () async {
      final api = _Api({'updated': 2, 'unread': 0});
      final repo = NotificationRepositoryImpl(api);
      expect(await repo.markAllRead(), 0);
      expect(
        api.calls.single.$2,
        '/notifications/api/v1/me/notifications/read-all',
      );
    });
  });

  group('the notification centre controller', () {
    late FakeNotificationRepository repo;
    late List<(String, String)> opened;
    late NotificationController controller;

    setUp(() {
      repo = FakeNotificationRepository()
        ..inboxItems = [
          _n('1'),
          _n('2', read: true),
          _n('3', type: NotificationTargetType.incident),
        ];
      opened = [];
      controller = NotificationController(
        repository: repo,
        navigate: (route, argument) async => opened.add((route, argument)),
      );
    });

    test('loads the feed and the unread count', () async {
      await controller.loadFeed();
      expect(controller.status.value, ViewStatus.success);
      expect(controller.notifications, hasLength(3));
      expect(controller.unread.value, 2);
    });

    test('opening an unread one marks it read and opens its record', () async {
      await controller.loadFeed();
      await controller.open(controller.notifications[2]);
      expect(repo.markedRead, ['3']);
      expect(opened, [(AppRoutes.incident, 'r3')]);
      expect(controller.notifications[2].read, isTrue);
      expect(controller.unread.value, 1);
    });

    test('opening a read one does not mark it again', () async {
      await controller.loadFeed();
      await controller.open(controller.notifications[1]);
      expect(repo.markedRead, isEmpty);
      expect(opened, [(AppRoutes.alertDetails, 'r2')]);
    });

    test('mark all read clears the badge and every dot', () async {
      await controller.loadFeed();
      await controller.markAllRead();
      expect(repo.readAllCalls, 1);
      expect(controller.unread.value, 0);
      expect(controller.notifications.every((n) => n.read), isTrue);
    });

    test('the unread filter and an empty answer', () async {
      repo.inboxItems = [_n('2', read: true)];
      await controller.setUnreadOnly(true);
      expect(controller.status.value, ViewStatus.empty);
    });

    test('pages load on demand', () async {
      repo
        ..pageSize = 2
        ..inboxItems = [_n('1'), _n('2'), _n('3')];
      await controller.loadFeed();
      expect(controller.hasMore, isTrue);
      await controller.loadMore();
      expect(controller.notifications.map((n) => n.id), ['1', '2', '3']);
      expect(controller.hasMore, isFalse);
    });
  });

  group('the notification centre page', () {
    tearDown(Get.reset);

    Future<FakeNotificationRepository> pump(WidgetTester tester) async {
      final repo = FakeNotificationRepository()
        ..inboxItems = [_n('1'), _n('2', read: true)];
      Get.put(
        NotificationController(repository: repo, navigate: (_, _) async {}),
      );
      await tester.pumpWidget(
        const GetMaterialApp(
          locale: Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: NotificationsPage(),
        ),
      );
      await tester.pumpAndSettle();
      return repo;
    }

    testWidgets('unread entries carry a dot; mark all read removes them', (
      tester,
    ) async {
      await pump(tester);
      expect(find.byKey(const Key('inbox.unread.1')), findsOneWidget);
      expect(find.byKey(const Key('inbox.unread.2')), findsNothing);

      await tester.tap(find.byKey(const Key('inbox.readAll')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('inbox.unread.1')), findsNothing);
    });

    testWidgets('an empty centre says so', (tester) async {
      final repo = FakeNotificationRepository();
      Get.put(
        NotificationController(repository: repo, navigate: (_, _) async {}),
      );
      await tester.pumpWidget(
        const GetMaterialApp(
          locale: Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: NotificationsPage(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('inbox.empty')), findsOneWidget);
    });
  });
}
