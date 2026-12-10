import 'dart:async';

import 'package:fleet_platform_mobile/core/location/location_service.dart';
import 'package:fleet_platform_mobile/core/theme/app_tokens.dart';
import 'package:fleet_platform_mobile/core/widgets/app_widgets.dart';
import 'package:fleet_platform_mobile/features/fleet/domain/entities/fleet_vehicle.dart';
import 'package:fleet_platform_mobile/features/fleet/domain/entities/vehicle_filter.dart';
import 'package:fleet_platform_mobile/features/fleet/presentation/controllers/fleet_controller.dart';
import 'package:fleet_platform_mobile/features/fleet/presentation/pages/live_map_page.dart';
import 'package:fleet_platform_mobile/features/fleet/presentation/pages/vehicles_page.dart';
import 'package:fleet_platform_mobile/features/shell/presentation/shell_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../../support/app_harness.dart';
import '../../support/fake_fleet.dart';

FleetVehicle vehicle(
  String id, {
  String tracking = 'MOVING',
  String? group,
  String? fleet,
}) => FleetVehicle(
  id: id,
  plate: 'P-$id',
  trackingRaw: tracking,
  groupName: group,
  fleetName: fleet,
  lastFixAt: DateTime.now().toUtc(),
);

void main() {
  final now = DateTime.now().toUtc();

  group('VehicleFilter', () {
    test('none is empty and matches every vehicle', () {
      expect(VehicleFilter.none.isEmpty, isTrue);
      expect(VehicleFilter.none.activeCount, 0);
      expect(VehicleFilter.none.matches(vehicle('1'), now), isTrue);
    });

    test('several states count as one filter; group and branch one each', () {
      const filter = VehicleFilter(
        statuses: {VehicleLiveStatus.moving, VehicleLiveStatus.idle},
        group: 'التوزيع',
        branch: 'دمشق',
      );
      expect(filter.activeCount, 3);
      expect(
        const VehicleFilter(
          statuses: {VehicleLiveStatus.moving, VehicleLiveStatus.idle},
        ).activeCount,
        1,
      );
      expect(filter.singleStatus, isNull);
      expect(
        const VehicleFilter(statuses: {VehicleLiveStatus.idle}).singleStatus,
        VehicleLiveStatus.idle,
      );
    });

    test('«or» inside the states, «and» between the fields (S02 rule 1)', () {
      const filter = VehicleFilter(
        statuses: {VehicleLiveStatus.moving, VehicleLiveStatus.idle},
        group: 'التوزيع',
      );
      expect(filter.matches(vehicle('1', group: 'التوزيع'), now), isTrue);
      expect(
        filter.matches(vehicle('2', tracking: 'IDLE', group: 'التوزيع'), now),
        isTrue,
      );
      expect(
        filter.matches(
          vehicle('3', tracking: 'STOPPED', group: 'التوزيع'),
          now,
        ),
        isFalse,
        reason: 'right group, wrong state',
      );
      expect(
        filter.matches(vehicle('4', group: 'التبريد'), now),
        isFalse,
        reason: 'right state, wrong group',
      );
      expect(
        filter.matches(vehicle('5'), now),
        isFalse,
        reason: 'a vehicle with no group never matches a group filter',
      );
    });

    test(
      'the scope ignores the states, so the quick chips count inside it',
      () {
        const filter = VehicleFilter(
          statuses: {VehicleLiveStatus.idle},
          branch: 'دمشق',
        );
        expect(filter.matchesScope(vehicle('1', fleet: 'دمشق')), isTrue);
        expect(filter.matchesScope(vehicle('2', fleet: 'حلب')), isFalse);
      },
    );

    test('equal filters are equal whatever the order of the states', () {
      expect(
        const VehicleFilter(
          statuses: {VehicleLiveStatus.moving, VehicleLiveStatus.idle},
        ),
        const VehicleFilter(
          statuses: {VehicleLiveStatus.idle, VehicleLiveStatus.moving},
        ),
      );
    });
  });

  group('S02 on the vehicle list and the map', () {
    late AppHarness harness;

    setUp(() {
      harness = AppHarness()..home = FakeHomeRepository(designSnapshot);
      // 1 moving · 2 stopped · 3 moving · 4 idle · 5 stolen, over three groups and three branches.
      harness.vehicles.vehicles = [
        demoVehicle(
          id: '1',
          plate: '111-1111',
          groupName: 'التوزيع',
          fleetName: 'دمشق',
        ),
        demoVehicle(
          id: '2',
          plate: '222-2222',
          tracking: 'STOPPED',
          groupName: 'التوزيع',
          fleetName: 'حلب',
        ),
        demoVehicle(
          id: '3',
          plate: '333-3333',
          groupName: 'التبريد',
          fleetName: 'دمشق',
        ),
        demoVehicle(
          id: '4',
          plate: '444-4444',
          tracking: 'IDLE',
          groupName: 'التبريد',
          fleetName: 'حمص',
        ),
        demoVehicle(
          id: '5',
          plate: '555-5555',
          lifecycle: 'STOLEN',
          groupName: 'الإدارة',
          fleetName: 'دمشق',
        ),
      ];
      harness.register();
      harness.signIn(managerSession());
    });

    Future<void> openTab(WidgetTester tester, int tab) async {
      AppHarness.phoneScreen(tester);
      await tester.pumpWidget(harness.app(route: routes.home));
      await tester.pumpAndSettle();
      Get.find<ShellController>().select(tab);
      await tester.pumpAndSettle();
    }

    Future<void> openSheet(WidgetTester tester, String prefix) async {
      await tester.tap(find.byKey(Key('$prefix.filters.open')));
      await tester.pumpAndSettle();
    }

    Future<void> tapPill(WidgetTester tester, String key) async {
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    String applyLabel(WidgetTester tester) => tester
        .widget<PrimaryButton>(find.byKey(const Key('filters.apply')))
        .label;

    bool pillSelected(WidgetTester tester, String key) {
      final box = tester.widget<Container>(
        find
            .descendant(
              of: find.byKey(Key(key)),
              matching: find.byType(Container),
            )
            .first,
      );
      final border = (box.decoration! as BoxDecoration).border! as Border;
      return border.top.color == AppColors.primary;
    }

    Finder rows(String id) => find.byKey(Key('vehicle-$id'));

    testWidgets(
      'the sheet lists the states, the groups and the branches of the fleet',
      (tester) async {
        await openTab(tester, 2);
        await openSheet(tester, 'vehicles');

        expect(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.text('الفلاتر'),
          ),
          findsOneWidget,
        );
        for (final state in [
          'moving',
          'stopped',
          'idle',
          'offline',
          'alert',
          'stolen',
        ]) {
          expect(find.byKey(Key('filters.status.$state')), findsOneWidget);
        }
        for (final name in ['التوزيع', 'التبريد', 'الإدارة']) {
          expect(find.byKey(Key('filters.group.$name')), findsOneWidget);
        }
        for (final name in ['دمشق', 'حلب', 'حمص']) {
          expect(find.byKey(Key('filters.branch.$name')), findsOneWidget);
        }
        expect(applyLabel(tester), 'عرض 5 مركبات');
        expect(
          pillSelected(tester, 'filters.group.all'),
          isTrue,
          reason: 'no group chosen: «الكل» is selected',
        );

        await AppHarness.dispose(tester);
      },
    );

    testWidgets(
      'several states: the count follows each change and the list shows them on apply',
      (tester) async {
        await openTab(tester, 2);
        await openSheet(tester, 'vehicles');

        await tapPill(tester, 'filters.status.moving');
        expect(applyLabel(tester), 'عرض مركبتين');
        await tapPill(tester, 'filters.status.stopped');
        expect(applyLabel(tester), 'عرض 3 مركبات');

        await tester.tap(find.byKey(const Key('filters.apply')));
        await tester.pumpAndSettle();

        expect(rows('1'), findsOneWidget);
        expect(rows('2'), findsOneWidget);
        expect(rows('3'), findsOneWidget);
        expect(rows('4'), findsNothing);
        expect(rows('5'), findsNothing);
        expect(
          tester
              .widget<Text>(find.byKey(const Key('vehicles.filters.badge')))
              .data,
          '1',
          reason: 'two states are one filter',
        );

        await AppHarness.dispose(tester);
      },
    );

    testWidgets('group and branch narrow the result with «and»', (
      tester,
    ) async {
      await openTab(tester, 2);
      await openSheet(tester, 'vehicles');

      await tapPill(tester, 'filters.group.التوزيع');
      expect(applyLabel(tester), 'عرض مركبتين');
      await tapPill(tester, 'filters.branch.دمشق');
      expect(applyLabel(tester), 'عرض مركبة واحدة');

      await tester.tap(find.byKey(const Key('filters.apply')));
      await tester.pumpAndSettle();

      expect(rows('1'), findsOneWidget);
      expect(rows('2'), findsNothing);
      expect(
        tester
            .widget<Text>(find.byKey(const Key('vehicles.filters.badge')))
            .data,
        '2',
      );

      await AppHarness.dispose(tester);
    });

    testWidgets('a combination with no vehicles disables the button', (
      tester,
    ) async {
      await openTab(tester, 2);
      await openSheet(tester, 'vehicles');

      await tapPill(tester, 'filters.group.الإدارة');
      await tapPill(tester, 'filters.branch.حلب');

      expect(applyLabel(tester), 'لا توجد مركبات');
      expect(
        tester
            .widget<PrimaryButton>(find.byKey(const Key('filters.apply')))
            .onPressed,
        isNull,
      );

      await AppHarness.dispose(tester);
    });

    testWidgets('«مسح الكل» resets the fields and keeps the sheet open', (
      tester,
    ) async {
      await openTab(tester, 2);
      await openSheet(tester, 'vehicles');
      await tapPill(tester, 'filters.status.idle');
      await tapPill(tester, 'filters.group.التبريد');
      expect(applyLabel(tester), 'عرض مركبة واحدة');

      await tester.ensureVisible(find.byKey(const Key('filters.clear')));
      await tester.tap(find.byKey(const Key('filters.clear')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('filters.apply')), findsOneWidget);
      expect(applyLabel(tester), 'عرض 5 مركبات');
      expect(pillSelected(tester, 'filters.status.idle'), isFalse);
      expect(pillSelected(tester, 'filters.group.all'), isTrue);

      await AppHarness.dispose(tester);
    });

    testWidgets('closing the sheet without applying changes nothing', (
      tester,
    ) async {
      await openTab(tester, 2);
      await openSheet(tester, 'vehicles');
      await tapPill(tester, 'filters.status.stolen');

      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('filters.apply')), findsNothing);
      expect(rows('1'), findsOneWidget);
      expect(rows('4'), findsOneWidget);
      expect(find.byKey(const Key('vehicles.filters.badge')), findsNothing);

      await AppHarness.dispose(tester);
    });

    testWidgets(
      'the filters are kept for the session, and the quick chips and the sheet stay in step',
      (tester) async {
        await openTab(tester, 2);
        await openSheet(tester, 'vehicles');
        await tapPill(tester, 'filters.status.moving');
        await tapPill(tester, 'filters.status.idle');
        await tester.tap(find.byKey(const Key('filters.apply')));
        await tester.pumpAndSettle();
        expect(rows('1'), findsOneWidget);
        expect(rows('4'), findsOneWidget);
        expect(rows('2'), findsNothing);

        // Another tab and back: the filter is still there, and the sheet opens on it.
        Get.find<ShellController>().select(0);
        await tester.pumpAndSettle();
        Get.find<ShellController>().select(2);
        await tester.pumpAndSettle();
        expect(rows('2'), findsNothing);
        await openSheet(tester, 'vehicles');
        expect(pillSelected(tester, 'filters.status.moving'), isTrue);
        expect(pillSelected(tester, 'filters.status.idle'), isTrue);
        expect(pillSelected(tester, 'filters.status.stopped'), isFalse);
        await tester.tapAt(const Offset(20, 20));
        await tester.pumpAndSettle();

        // A quick chip replaces the states with that one; «الكل» clears them.
        final stopped = find.descendant(
          of: find.byType(VehiclesPage),
          matching: find.text('متوقفة'),
        );
        await tester.ensureVisible(stopped);
        await tester.tap(stopped);
        await tester.pumpAndSettle();
        expect(rows('2'), findsOneWidget);
        expect(rows('1'), findsNothing);
        expect(Get.find<VehicleBrowseController>().filter.value.statuses, {
          VehicleLiveStatus.stopped,
        });

        final all = find.descendant(
          of: find.byType(VehiclesPage),
          matching: find.text('الكل'),
        );
        await tester.ensureVisible(all);
        await tester.tap(all);
        await tester.pumpAndSettle();
        expect(rows('1'), findsOneWidget);
        expect(rows('4'), findsOneWidget);
        expect(find.byKey(const Key('vehicles.filters.badge')), findsNothing);

        await AppHarness.dispose(tester);
      },
    );

    testWidgets(
      'the quick chips count inside the chosen group, and an empty result offers to clear the filters',
      (tester) async {
        await openTab(tester, 2);
        await openSheet(tester, 'vehicles');
        await tapPill(tester, 'filters.group.التبريد');
        await tester.tap(find.byKey(const Key('filters.apply')));
        await tester.pumpAndSettle();

        final fleet = Get.find<FleetController>();
        final browse = Get.find<VehicleBrowseController>();
        final counts = fleet.counts(within: browse.filter.value);
        expect(counts.values.fold(0, (a, b) => a + b), 2);
        expect(counts[VehicleLiveStatus.idle], 1);
        expect(counts[VehicleLiveStatus.stopped], isNull);

        // A search that matches nothing inside the group: the message offers the filters first.
        await tester.enterText(
          find.byKey(const Key('vehicles.search')),
          'zzzz',
        );
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        final clear = find.widgetWithText(OutlinedButton, 'مسح الفلاتر');
        expect(clear, findsOneWidget);
        await tester.tap(clear);
        await tester.pumpAndSettle();
        expect(browse.filter.value.isEmpty, isTrue);

        await AppHarness.dispose(tester);
      },
    );

    testWidgets('the map filters its markers with the same sheet', (
      tester,
    ) async {
      await openTab(tester, 1);
      for (final id in ['1', '2', '3', '4', '5']) {
        expect(find.byKey(Key('marker-$id')), findsOneWidget);
      }

      await openSheet(tester, 'map');
      await tapPill(tester, 'filters.group.التبريد');
      expect(applyLabel(tester), 'عرض مركبتين');
      await tester.tap(find.byKey(const Key('filters.apply')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('marker-3')), findsOneWidget);
      expect(find.byKey(const Key('marker-4')), findsOneWidget);
      expect(find.byKey(const Key('marker-1')), findsNothing);
      expect(find.byKey(const Key('marker-5')), findsNothing);
      expect(
        tester.widget<Text>(find.byKey(const Key('map.filters.badge'))).data,
        '1',
      );

      await AppHarness.dispose(tester);
    });
  });

  group('«موقعي» on the map', () {
    late AppHarness harness;

    setUp(() {
      harness = AppHarness()..home = FakeHomeRepository(designSnapshot);
      harness.register();
      harness.signIn(managerSession());
    });

    Future<void> openMap(WidgetTester tester) async {
      AppHarness.phoneScreen(tester);
      await tester.pumpWidget(harness.app(route: routes.home));
      await tester.pumpAndSettle();
      Get.find<ShellController>().select(1);
      await tester.pumpAndSettle();
    }

    Future<void> tapMyLocation(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('map.myLocation')));
      await tester.pumpAndSettle();
    }

    testWidgets('a found position is shown as a dot, and nothing is said', (
      tester,
    ) async {
      await openMap(tester);
      expect(find.byKey(const Key('map.myPosition')), findsNothing);

      await tapMyLocation(tester);

      expect(harness.location.requests, 1);
      expect(find.byKey(const Key('map.myPosition')), findsOneWidget);
      expect(find.byKey(const Key('map.locationIssue')), findsNothing);
      final live = Get.find<LiveMapController>();
      expect(live.myPosition.value, isNotNull);
      expect(live.myPosition.value!.latitude, closeTo(33.5138, 1e-6));

      await AppHarness.dispose(tester);
    });

    testWidgets(
      'a refused permission is explained and opens the app settings',
      (tester) async {
        harness.location.result = const LocationResult.failure(
          LocationOutcome.deniedForever,
        );
        await openMap(tester);

        await tapMyLocation(tester);

        expect(find.byKey(const Key('map.myPosition')), findsNothing);
        expect(
          find.text(
            'تعذّر تحديد موقعك لأن إذن الوصول إلى الموقع مرفوض. يُرجى تفعيله من إعدادات الهاتف.',
          ),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('map.locationSettings')));
        await tester.pumpAndSettle();
        expect(harness.location.appSettingsOpened, 1);
        expect(harness.location.locationSettingsOpened, 0);

        await AppHarness.dispose(tester);
      },
    );

    testWidgets('a denied permission (can be asked again) says the same', (
      tester,
    ) async {
      harness.location.result = const LocationResult.failure(
        LocationOutcome.denied,
      );
      await openMap(tester);

      await tapMyLocation(tester);

      expect(find.byKey(const Key('map.locationIssue')), findsOneWidget);
      expect(find.byKey(const Key('map.locationSettings')), findsOneWidget);

      await AppHarness.dispose(tester);
    });

    testWidgets('a switched-off location service opens the location settings', (
      tester,
    ) async {
      harness.location.result = const LocationResult.failure(
        LocationOutcome.serviceOff,
      );
      await openMap(tester);

      await tapMyLocation(tester);

      expect(
        find.text('خدمة الموقع معطّلة على الهاتف. فعّلها وحاول مرة أخرى.'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('map.locationSettings')));
      await tester.pumpAndSettle();
      expect(harness.location.locationSettingsOpened, 1);
      expect(harness.location.appSettingsOpened, 0);

      await AppHarness.dispose(tester);
    });

    testWidgets(
      'no fix: a message with no settings button, then a retry works',
      (tester) async {
        harness.location.result = const LocationResult.failure(
          LocationOutcome.failed,
        );
        await openMap(tester);

        await tapMyLocation(tester);

        expect(
          find.text('تعذّر تحديد موقعك حالياً. حاول مرة أخرى.'),
          findsOneWidget,
        );
        expect(find.byKey(const Key('map.locationSettings')), findsNothing);

        harness.location.result = const LocationResult.found(33.51, 36.29);
        await tapMyLocation(tester);

        expect(find.byKey(const Key('map.locationIssue')), findsNothing);
        expect(find.byKey(const Key('map.myPosition')), findsOneWidget);
        expect(harness.location.requests, 2);

        await AppHarness.dispose(tester);
      },
    );

    testWidgets(
      'while locating the button shows progress and a second tap asks nothing',
      (tester) async {
        final hold = Completer<LocationResult>();
        harness.location.hold = hold;
        await openMap(tester);

        await tester.tap(find.byKey(const Key('map.myLocation')));
        await tester.pump();
        expect(
          find.descendant(
            of: find.byKey(const Key('map.myLocation')),
            matching: find.byType(CircularProgressIndicator),
          ),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('map.myLocation')));
        await tester.pump();
        expect(harness.location.requests, 1);

        hold.complete(const LocationResult.found(33.51, 36.29));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('map.myPosition')), findsOneWidget);

        await AppHarness.dispose(tester);
      },
    );

    testWidgets('the message can be closed', (tester) async {
      harness.location.result = const LocationResult.failure(
        LocationOutcome.denied,
      );
      await openMap(tester);
      await tapMyLocation(tester);

      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('map.locationIssue')),
          matching: find.byIcon(Icons.close),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('map.locationIssue')), findsNothing);

      await AppHarness.dispose(tester);
    });
  });
}
