// Live checks against the real gateway. They are skipped unless LIVE_GATEWAY=true, so the normal test run never
// touches a server.
//
//   flutter test --dart-define-from-file=env/dev.json --dart-define=LIVE_GATEWAY=true test/live/gateway_live_test.dart
//
// Authenticated checks also need a test account in the environment (never committed):
//   LIVE_LOGIN_IDENTIFIER, LIVE_PASSWORD, and optionally LIVE_REPORT_PATH to save the OK/FAIL report.
import 'dart:io';

import 'package:fleet_platform_mobile/core/config/app_config.dart';
import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/core/network/api_client.dart';
import 'package:fleet_platform_mobile/core/network/api_endpoints.dart';
import 'package:fleet_platform_mobile/core/network/dio_factory.dart';
import 'package:fleet_platform_mobile/core/network/json_reader.dart';
import 'package:fleet_platform_mobile/core/network/token_refresher.dart';
import 'package:fleet_platform_mobile/core/realtime/realtime_client.dart';
import 'package:fleet_platform_mobile/core/realtime/realtime_transport.dart';
import 'package:fleet_platform_mobile/core/session/session_events.dart';
import 'package:fleet_platform_mobile/core/storage/token_storage.dart';
import 'package:fleet_platform_mobile/features/alerts/data/datasources/alert_remote_data_source.dart';
import 'package:fleet_platform_mobile/features/alerts/data/repositories/alert_repository_impl.dart';
import 'package:fleet_platform_mobile/features/alerts/domain/entities/alert.dart';
import 'package:fleet_platform_mobile/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:fleet_platform_mobile/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:fleet_platform_mobile/features/auth/domain/entities/sign_in_result.dart';
import 'package:fleet_platform_mobile/features/commands/data/datasources/command_remote_data_source.dart';
import 'package:fleet_platform_mobile/features/commands/data/repositories/command_repository_impl.dart';
import 'package:fleet_platform_mobile/features/dashboard/data/repositories/dashboard_repository_impl.dart';
import 'package:fleet_platform_mobile/features/fleet/data/datasources/vehicle_remote_data_source.dart';
import 'package:fleet_platform_mobile/features/fleet/data/repositories/vehicle_repository_impl.dart';
import 'package:fleet_platform_mobile/features/fleet/domain/entities/vehicle.dart';
import 'package:fleet_platform_mobile/features/geofences/data/datasources/geofence_remote_data_source.dart';
import 'package:fleet_platform_mobile/features/geofences/data/repositories/geofence_repository_impl.dart';
import 'package:fleet_platform_mobile/features/geofences/domain/entities/geofence.dart';
import 'package:fleet_platform_mobile/features/incidents/data/datasources/incident_remote_data_source.dart';
import 'package:fleet_platform_mobile/features/incidents/data/repositories/incident_repository_impl.dart';
import 'package:fleet_platform_mobile/features/incidents/domain/entities/incident.dart';
import 'package:fleet_platform_mobile/features/tracking/data/datasources/tracking_remote_data_source.dart';
import 'package:fleet_platform_mobile/features/trips/data/datasources/trip_remote_data_source.dart';
import 'package:fleet_platform_mobile/features/trips/data/repositories/trip_repository_impl.dart';
import 'package:fleet_platform_mobile/features/trips/domain/entities/trip.dart';
import 'package:flutter_test/flutter_test.dart';

const bool _liveEnabled = bool.fromEnvironment('LIVE_GATEWAY');
const String _liveSkip =
    'Run with --dart-define=LIVE_GATEWAY=true to call the real gateway';

Future<void> _until(
  bool Function() condition, {
  required Duration timeout,
}) async {
  final deadline = DateTime.now().add(timeout);
  while (!condition() && DateTime.now().isBefore(deadline)) {
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
}

void main() {
  group('live gateway, no session', () {
    late Uri base;
    late SessionEvents events;
    late InMemoryTokenStorage tokens;
    late ApiNetwork network;

    setUp(() {
      base = AppConfig.apiBaseUri();
      events = SessionEvents();
      tokens = InMemoryTokenStorage();
      network = ApiNetwork(
        baseUri: base,
        tokens: tokens,
        sessionEvents: events,
      );
    });

    tearDown(() async {
      await events.dispose();
    });

    test('the configured base is the Gateway on 8080, at its root', () {
      expect(base.toString(), 'http://173.208.151.104:8080');
    });

    test('gateway health answers UP', () async {
      final body = await ApiClient(network.dio).get(ApiEndpoints.gatewayHealth);
      expect(
        JsonReader.string(
          JsonReader.asObject(body, context: 'health'),
          'status',
        ),
        'UP',
      );
    });

    test('sign-in with a nonexistent account is refused as unauthorized AUTH-001', () async {
      final repository = AuthRepositoryImpl(
        remote: AuthRemoteDataSource(ApiClient(network.dio)),
        tokens: tokens,
      );

      await expectLater(
        repository.signIn(
          identifier:
              'live-check-${DateTime.now().microsecondsSinceEpoch}@invalid.example',
          password: 'not-a-real-password',
        ),
        throwsA(
          isA<AppFailure>()
              .having((f) => f.kind, 'kind', FailureKind.unauthorized)
              .having((f) => f.code, 'code', 'AUTH-001')
              .having((f) => f.statusCode, 'status', 401),
        ),
      );
      expect(await tokens.read(), isNull);
    });

    test(
      'a protected call without a session ends the session (UA000)',
      () async {
        await expectLater(
          ApiClient(network.dio).get(ApiEndpoints.myPermissions),
          throwsA(
            isA<AppFailure>()
                .having((f) => f.kind, 'kind', FailureKind.sessionEnded)
                .having((f) => f.code, 'code', 'UA000'),
          ),
        );
      },
    );

    test(
      'a refresh with a bogus refresh token is refused (AUTH-003)',
      () async {
        final refresher = ApiNetwork(
          baseUri: base,
          tokens: InMemoryTokenStorage(
            const AuthTokens(accessToken: 'bogus', refreshToken: 'bogus'),
          ),
          sessionEvents: events,
        ).refresher;

        expect(await refresher.refresh(), RefreshOutcome.denied);
      },
    );

    test('the realtime socket refuses an invalid token and the client stops offline', () async {
      final realtime = RealtimeClient(
        resolveHandshake: () async => RealtimeHandshake(
          uri: AppConfig.realtimeUriFor(base),
          headers: const {'Authorization': 'Bearer invalid'},
        ),
        transportFactory: WebSocketRealtimeTransport.new,
        tokenRefresher: network.refresher,
      );
      addTearDown(realtime.dispose);
      final seen = <RealtimeState>[];
      final subscription = realtime.states.listen(seen.add);
      addTearDown(subscription.cancel);

      await realtime.start();
      await _until(
        () => realtime.state == RealtimeState.offline,
        timeout: const Duration(seconds: 30),
      );

      expect(realtime.state, RealtimeState.offline);
      expect(seen, isNot(contains(RealtimeState.live)));
    });
  }, skip: _liveEnabled ? null : _liveSkip);

  final identifier = Platform.environment['LIVE_LOGIN_IDENTIFIER'];
  final password = Platform.environment['LIVE_PASSWORD'];
  final canSignIn =
      _liveEnabled &&
      identifier != null &&
      identifier.isNotEmpty &&
      password != null;

  group(
    'live gateway, with a test account',
    () {
      test('every read endpoint reports OK or its real failure', () async {
        final base = AppConfig.apiBaseUri();
        final events = SessionEvents();
        final tokens = InMemoryTokenStorage();
        final network = ApiNetwork(
          baseUri: base,
          tokens: tokens,
          sessionEvents: events,
        );
        final api = ApiClient(network.dio);
        final lines = <String>[];

        Future<void> check(String name, Future<String> Function() call) async {
          try {
            lines.add('OK    $name ${await call()}');
          } on AppFailure catch (failure) {
            lines.add(
              'FAIL  $name kind=${failure.kind.name} status=${failure.statusCode} code=${failure.code}',
            );
          }
        }

        // A company admin gets the e-mailed code step first: give it as LIVE_VERIFICATION_CODE on a second run.
        final repository = AuthRepositoryImpl(
          remote: AuthRemoteDataSource(api),
          tokens: tokens,
        );
        final code = Platform.environment['LIVE_VERIFICATION_CODE'];
        final result = await repository.signIn(
          identifier: identifier!,
          password: password!,
          verificationCode: code == null || code.isEmpty ? null : code,
        );
        if (result is VerificationRequired) {
          stdout.writeln(
            'Code step: a code was e-mailed. Run again with LIVE_VERIFICATION_CODE=<code>.',
          );
          return;
        }
        final session = (result as SignedIn).session;
        lines.add(
          'OK    sign-in user=${session.user.id} roles=${session.user.roles.length}',
        );

        final now = DateTime.now().toUtc();
        final today = now.toIso8601String().substring(0, 10);
        final weekAgo = now
            .subtract(const Duration(days: 7))
            .toIso8601String()
            .substring(0, 10);
        final vehicleRepository = VehicleRepositoryImpl(
          remote: VehicleRemoteDataSource(api),
        );
        final vehicles = await vehicleRepository.searchVehicles(
          const VehicleQuery(size: 5),
        );
        lines.add('OK    vehicles total=${vehicles.totalElements}');
        final vehicleId = vehicles.items.isEmpty
            ? null
            : vehicles.items.first.id;

        await check('vehicle status', () async {
          if (vehicleId == null) return '(no vehicle)';
          final status = await vehicleRepository.getVehicleStatus(vehicleId);
          return 'tracking=${status.trackingStatusRaw}';
        });
        await check('vehicle details', () async {
          if (vehicleId == null) return '(no vehicle)';
          final vehicle = await vehicleRepository.getVehicle(vehicleId);
          return 'plate=${vehicle.plate}';
        });
        await check('current driver', () async {
          if (vehicleId == null) return '(no vehicle)';
          final driver = await vehicleRepository.getCurrentDriver(vehicleId);
          return driver == null ? 'none assigned' : 'driver=${driver.driverId}';
        });
        await check('latest location (tracking REST)', () async {
          if (vehicleId == null) return '(no vehicle)';
          final location = await TrackingRemoteDataSource(api)
              .latestLocation(vehicleId);
          return 'lat=${location.latitude}';
        });
        await check('trip-service list', () async {
          final page = await TripRemoteDataSource(api).searchTrips(
            TripQuery(from: weekAgo, to: today, status: 'COMPLETED'),
          );
          return 'items=${page.items.length}';
        });
        await check('trips (report first, trip service fallback)', () async {
          final result =
              await TripRepositoryImpl(remote: TripRemoteDataSource(api))
                  .searchTrips(
                    TripQuery(from: weekAgo, to: today, status: 'COMPLETED'),
                  );
          return 'source=${result.source.name} items=${result.page.items.length}';
        });
        await check('alert occurrences', () async {
          final page = await AlertRepositoryImpl(
            remote: AlertRemoteDataSource(api),
          ).listAlerts(const AlertQuery(size: 5));
          return 'items=${page.items.length} total=${page.totalElements}';
        });
        await check('alert types', () async {
          final page = await AlertRepositoryImpl(
            remote: AlertRemoteDataSource(api),
          ).listAlertTypes(size: 5);
          return 'items=${page.items.length}';
        });
        await check('incidents', () async {
          final page = await IncidentRepositoryImpl(
            remote: IncidentRemoteDataSource(api),
          ).listIncidents(const IncidentQuery(size: 5));
          return 'items=${page.items.length} total=${page.totalElements}';
        });
        await check('incident types', () async {
          final page = await IncidentRepositoryImpl(
            remote: IncidentRemoteDataSource(api),
          ).listIncidentTypes(size: 5);
          return 'items=${page.items.length}';
        });
        await check('geofences', () async {
          final page = await GeofenceRepositoryImpl(
            remote: GeofenceRemoteDataSource(api),
          ).listGeofences(const GeofenceQuery(size: 5));
          return 'items=${page.items.length} total=${page.totalElements}';
        });
        await check('dashboard summary', () async {
          final summary = await DashboardRepositoryImpl(api: api).getSummary();
          return 'vehicles=${summary.kpis.vehiclesTotal}';
        });
        await check('dashboard alerts per day', () async {
          final days = await DashboardRepositoryImpl(api: api)
              .getAlertsPerDay();
          return 'days=${days.length}';
        });
        await check('dashboard offline vehicles', () async {
          final items = await DashboardRepositoryImpl(api: api)
              .getOfflineVehicles();
          return 'items=${items.length}';
        });
        await check('maintenance due', () async {
          final items = await DashboardRepositoryImpl(api: api)
              .getMaintenanceDue();
          return 'items=${items.length}';
        });
        await check('maintenance plan counts', () async {
          final counts = await DashboardRepositoryImpl(api: api)
              .getMaintenancePlanCounts();
          return 'overdue=${counts.overdue} dueSoon=${counts.dueSoon}';
        });
        await check('maintenance log', () async {
          final page = await DashboardRepositoryImpl(api: api)
              .getMaintenanceLog(from: weekAgo, to: today);
          return 'items=${page.items.length}';
        });
        await check('command types', () async {
          final types = await CommandRepositoryImpl(
            remote: CommandRemoteDataSource(api),
          ).listCommandTypes();
          return 'items=${types.length}';
        });

        final realtime = RealtimeClient(
          resolveHandshake: () async {
            final current = await tokens.read();
            return RealtimeHandshake(
              uri: AppConfig.realtimeUriFor(base),
              headers: {'Authorization': 'Bearer ${current?.accessToken}'},
            );
          },
          transportFactory: WebSocketRealtimeTransport.new,
          tokenRefresher: network.refresher,
        );
        await realtime.start();
        await _until(
          () => realtime.state == RealtimeState.live,
          timeout: const Duration(seconds: 20),
        );
        lines.add(
          realtime.state == RealtimeState.live
              ? 'OK    realtime connected at ${AppConfig.realtimeUriFor(base)}'
              : 'FAIL  realtime state=${realtime.state.name}',
        );
        await realtime.dispose();
        await events.dispose();

        stdout.writeln(lines.join('\n'));
        final reportPath = Platform.environment['LIVE_REPORT_PATH'];
        if (reportPath != null && reportPath.isNotEmpty) {
          File(reportPath).writeAsStringSync(lines.join('\n'));
        }
        expect(lines.first, startsWith('OK    sign-in'));
      });
    },
    skip: canSignIn
        ? null
        : 'Set LIVE_GATEWAY=true, LIVE_LOGIN_IDENTIFIER and LIVE_PASSWORD',
  );
}
