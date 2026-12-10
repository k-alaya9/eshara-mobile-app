import 'package:dio/dio.dart';
import 'package:fleet_platform_mobile/core/cache/cache_store.dart';
import 'package:fleet_platform_mobile/core/connectivity/connectivity_service.dart';
import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/core/network/token_refresher.dart';
import 'package:fleet_platform_mobile/core/realtime/realtime_client.dart';
import 'package:fleet_platform_mobile/core/realtime/realtime_frame.dart';
import 'package:fleet_platform_mobile/core/session/session_events.dart';
import 'package:fleet_platform_mobile/core/state/view_status.dart';
import 'package:fleet_platform_mobile/core/storage/token_storage.dart';
import 'package:fleet_platform_mobile/features/auth/presentation/controllers/auth_controller.dart';
import 'package:fleet_platform_mobile/features/fleet/domain/entities/fleet_vehicle.dart';
import 'package:fleet_platform_mobile/features/fleet/presentation/controllers/fleet_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth_repository.dart';
import '../../support/fake_fleet.dart';
import '../../support/fake_http_adapter.dart';
import '../../support/fake_realtime_transport.dart';

VehicleLocationFrame _frame(
  String id, {
  required DateTime at,
  double lat = 33.6,
  String? status = 'MOVING',
}) {
  return VehicleLocationFrame(
    vehicleId: id,
    latitude: lat,
    longitude: 36.3,
    speedKmh: 62,
    heading: 90,
    status: status,
    ignition: true,
    recordedAt: at,
  );
}

void main() {
  group('FleetVehicle', () {
    final now = DateTime.utc(2026, 11, 10, 12);
    FleetVehicle vehicle({
      String tracking = 'MOVING',
      String lifecycle = 'ACTIVE',
      Duration age = const Duration(seconds: 10),
    }) => FleetVehicle(
      id: '1',
      plate: '668-2093',
      name: 'فان 09',
      trackingRaw: tracking,
      lifecycleRaw: lifecycle,
      latitude: 33.5,
      longitude: 36.2,
      lastFixAt: now.subtract(age),
    );

    test('stolen and alert come first; no fix for 10 minutes is offline', () {
      expect(
        vehicle(lifecycle: 'STOLEN').statusAt(now),
        VehicleLiveStatus.stolen,
      );
      expect(vehicle(tracking: 'ALERT').statusAt(now), VehicleLiveStatus.alert);
      expect(
        vehicle(age: const Duration(minutes: 11)).statusAt(now),
        VehicleLiveStatus.offline,
      );
      expect(
        vehicle(
          tracking: 'IDLE',
          age: const Duration(minutes: 9),
        ).statusAt(now),
        VehicleLiveStatus.idle,
      );
    });

    test(
      'a live fix moves the vehicle; an older one is ignored (M08 rule 2)',
      () {
        final held = vehicle();
        final moved = held.withFrame(_frame('1', at: now, status: 'STOPPED'));
        expect(moved.latitude, 33.6);
        expect(moved.trackingRaw, 'STOPPED');
        expect(moved.live, isTrue);

        final late = moved.withFrame(
          _frame('1', at: now.subtract(const Duration(minutes: 1)), lat: 10),
        );
        expect(late.latitude, 33.6);
      },
    );

    test('search ignores hamza forms, Arabic digits, spaces and dashes', () {
      expect(normalizeSearch('٦٦٨-٢٠٩٣'), '6682093');
      expect(normalizeSearch('أحمد إبراهيم'), 'احمدابراهيم');
      final v = vehicle();
      expect(v.matches('٦٦٨'), isTrue);
      expect(v.matches('6682093'), isTrue);
      expect(v.matches('فان'), isTrue);
      expect(v.matches('شاحنة'), isFalse);
    });
  });

  group('FleetController', () {
    late AppHarness harness;
    late FakeVehicleRepository repository;
    late FakeAuthRepository authRepository;
    late MemoryCacheStore cache;

    FleetController build({RealtimeClient? realtime}) {
      final auth = AuthController(
        repository: authRepository,
        sessionEvents: SessionEvents(),
      )..applySession(managerSession());
      return FleetController(
        repository: repository,
        realtime: realtime,
        auth: auth,
        cache: cache,
        connectivity: ConnectivityService(
          changes: const Stream.empty(),
          check: () async => true,
        ),
      )..onInit();
    }

    setUp(() {
      Get.testMode = true;
      harness = AppHarness();
      repository = FakeVehicleRepository();
      authRepository = harness.authRepository;
      cache = MemoryCacheStore();
    });

    tearDown(Get.reset);

    test('loads every page, sorts stolen first then the newest fix, and counts over the whole fleet', () async {
      repository.vehicles = [
        for (var i = 0; i < 230; i++)
          demoVehicle(
            id: '$i',
            plate: 'P-$i',
            age: Duration(seconds: 10 + i),
          ),
        demoVehicle(
          id: 'stolen',
          plate: 'S-1',
          lifecycle: 'STOLEN',
          age: const Duration(minutes: 5),
        ),
      ];
      final fleet = build();
      await fleet.load();

      expect(fleet.vehicles, hasLength(231));
      expect(repository.searches, greaterThanOrEqualTo(3));
      final sorted = fleet.sorted();
      expect(sorted.first.id, 'stolen');
      expect(sorted[1].id, '0', reason: 'then the newest fix');
      expect(fleet.counts()[VehicleLiveStatus.moving], 230);
      expect(fleet.status.value, ViewStatus.success);
      fleet.onClose();
    });

    test('a live frame updates its vehicle in place', () async {
      final transport = FakeRealtimeTransport();
      final realtime = RealtimeClient(
        resolveHandshake: () async =>
            RealtimeHandshake(uri: Uri.parse('wss://gw.test/ws/realtime')),
        transportFactory: () => transport,
        tokenRefresher: TokenRefresher(
          tokens: InMemoryTokenStorage(const AuthTokens(accessToken: 'a')),
          dio: Dio()
            ..httpClientAdapter = FakeHttpAdapter((_, _) => jsonResponse(503)),
        ),
      );
      addTearDown(realtime.dispose);
      final fleet = build(realtime: realtime);
      await fleet.load();
      transport.receive('{"type":"connected"}');
      final at = DateTime.now().toUtc().add(const Duration(seconds: 1));
      transport.receive(
        '{"type":"vehicle.location.updated","eventId":"e1","vehicleId":"3",'
        '"latitude":33.7,"longitude":36.4,"speed":30,"status":"MOVING",'
        '"timestamp":"${at.toIso8601String()}"}',
      );
      await Future<void>.delayed(Duration.zero);

      final updated = fleet.vehicle('3')!;
      expect(updated.latitude, 33.7);
      expect(updated.live, isTrue);
      expect(updated.statusAt(fleet.now.value), VehicleLiveStatus.moving);
      expect(fleet.connection.value, RealtimeState.live);
      fleet.onClose();
    });

    test('the fleet is cached per user and company, and shown offline with its time', () async {
      final online = build();
      await online.load();
      online.onClose();
      expect(cache.read('fleet:u1:7'), isNotNull);

      repository.failure = const AppFailure(
        kind: FailureKind.network,
        message: 'offline',
      );
      final offline = build();
      await offline.load();

      expect(offline.vehicles, hasLength(5));
      expect(offline.offline.value, isTrue);
      expect(offline.lastSync.value, isNotNull);
      expect(offline.vehicles.values.every((v) => !v.live), isTrue);
      offline.onClose();
    });
  });
}
