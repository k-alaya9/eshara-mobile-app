import 'package:fleet_platform_mobile/core/cache/cache_store.dart';
import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/features/trips/presentation/controllers/trip_route_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../../support/app_harness.dart';
import '../../support/fake_alerts_trips.dart';

void main() {
  group('TripRouteController', () {
    test('the track splits into speed bands, with a dashed gap after 10 minutes of silence', () async {
      final repository = FakeTripRepository();
      final controller = TripRouteController(
        repository: repository,
        cache: MemoryCacheStore(),
        initialTrip: demoTrips().first,
      );
      await controller.load();
      controller.pause();

      final kinds = controller.segments.map((s) => s.kind).toList();
      expect(kinds, contains(SegmentKind.fast));
      expect(kinds, contains(SegmentKind.gap));
      expect(controller.stops, hasLength(1));
      expect(controller.speedLimitKmh, 100);

      controller.seek(1);
      expect(controller.currentPoint?.speedKmh, 0);
      controller.seek(0);
      expect(controller.currentPoint?.speedKmh, 10);
      controller.onClose();
    });

    test(
      'a route opened before is shown offline; others need a connection',
      () async {
        final repository = FakeTripRepository();
        final cache = MemoryCacheStore();
        final trip = demoTrips().first;
        final first = TripRouteController(
          repository: repository,
          cache: cache,
          initialTrip: trip,
        );
        await first.load();
        first.onClose();

        repository.failure = const AppFailure(
          kind: FailureKind.network,
          message: 'offline',
        );
        final again = TripRouteController(
          repository: repository,
          cache: cache,
          initialTrip: trip,
        );
        await again.load();
        expect(again.points, hasLength(6));
        again.onClose();

        final other = TripRouteController(
          repository: repository,
          cache: cache,
          initialTrip: demoTrips().last,
        );
        await other.load();
        expect(other.needsConnection, isTrue);
        other.onClose();
      },
    );
  });

  group('screens', () {
    late AppHarness harness;

    setUp(() {
      harness = AppHarness()..home = FakeHomeRepository(designSnapshot);
      harness.register();
      harness.signIn(managerSession());
    });

    Future<void> openTrips(WidgetTester tester) async {
      AppHarness.phoneScreen(tester);
      await tester.pumpWidget(harness.app(route: routes.home));
      await tester.pumpAndSettle();
      Get.toNamed<void>('/vehicle', arguments: '1');
      await tester.pumpAndSettle();
      await tester.tap(find.text('الرحلات'));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'M12: the summary is the report totals; a day lists the oldest trip first',
      (tester) async {
        await openTrips(tester);

        expect(currentRoute(), '/trips');
        expect(find.text('142 كم'), findsOneWidget);
        expect(find.text('4:38'), findsOneWidget);
        final first = tester.getTopLeft(find.byKey(const Key('trip-t1')));
        final second = tester.getTopLeft(find.byKey(const Key('trip-t2')));
        expect(first.dy, lessThan(second.dy));
        expect(find.text('14.2 كم · 31 د · 104 كم/س'), findsOneWidget);
        expect(harness.trips.queries.last.vehicleId, '1');
        expect(harness.trips.queries.last.status, 'COMPLETED');

        await AppHarness.dispose(tester);
      },
    );

    testWidgets('yesterday asks the report for yesterday only', (tester) async {
      await openTrips(tester);

      await tester.tap(find.byKey(const Key('trips.period.yesterday')));
      await tester.pumpAndSettle();

      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final day =
          '${yesterday.year}-${yesterday.month.toString().padLeft(2, '0')}-'
          '${yesterday.day.toString().padLeft(2, '0')}';
      expect(harness.trips.queries.last.from, day);
      expect(harness.trips.queries.last.to, day);

      await AppHarness.dispose(tester);
    });

    testWidgets(
      'M13: a trip opens its route with the summary and plays; the speed cycles',
      (tester) async {
        await openTrips(tester);

        await tester.tap(find.byKey(const Key('trip-t2')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(currentRoute(), '/trip');
        expect(find.text('14.2 كم'), findsOneWidget);
        expect(find.text('31 د'), findsOneWidget);
        expect(find.text('104'), findsOneWidget);
        expect(Get.find<TripRouteController>().playing.value, isTrue);

        await tester.tap(find.byKey(const Key('route.speed')));
        await tester.pump();
        expect(find.text('×8'), findsOneWidget);

        await tester.tap(find.byKey(const Key('route.play')));
        await tester.pump();
        expect(Get.find<TripRouteController>().playing.value, isFalse);

        await AppHarness.dispose(tester);
      },
    );
  });
}
