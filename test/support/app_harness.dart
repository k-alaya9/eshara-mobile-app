import 'package:fleet_platform_mobile/features/auth/domain/repositories/mfa_repository.dart';
import 'package:fleet_platform_mobile/app/app_routes.dart';
import 'package:fleet_platform_mobile/app/fleet_app.dart';
import 'package:fleet_platform_mobile/core/cache/cache_store.dart';
import 'package:fleet_platform_mobile/core/connectivity/connectivity_service.dart';
import 'package:fleet_platform_mobile/core/location/location_service.dart';
import 'package:fleet_platform_mobile/core/map/map_view.dart';
import 'package:fleet_platform_mobile/core/localization/locale_controller.dart';
import 'package:fleet_platform_mobile/core/session/session_events.dart';
import 'package:fleet_platform_mobile/core/storage/app_preferences.dart';
import 'package:fleet_platform_mobile/core/storage/token_storage.dart';
import 'package:fleet_platform_mobile/core/theme/app_tokens.dart';
import 'package:fleet_platform_mobile/core/theme/theme_controller.dart';
import 'package:fleet_platform_mobile/features/auth/domain/entities/auth_session.dart';
import 'package:fleet_platform_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:fleet_platform_mobile/features/auth/presentation/controllers/auth_controller.dart';
import 'package:fleet_platform_mobile/features/account/domain/sessions.dart';
import 'package:fleet_platform_mobile/features/alerts/domain/repositories/alert_repository.dart';
import 'package:fleet_platform_mobile/features/commands/domain/repositories/command_repository.dart';
import 'package:fleet_platform_mobile/features/fleet/domain/repositories/vehicle_repository.dart';
import 'package:fleet_platform_mobile/features/geofences/domain/repositories/geofence_repository.dart';
import 'package:fleet_platform_mobile/features/maintenance/domain/maintenance.dart';
import 'package:fleet_platform_mobile/features/home/data/home_repository.dart';
import 'package:fleet_platform_mobile/features/incidents/domain/repositories/incident_repository.dart';
import 'package:fleet_platform_mobile/features/theft/domain/theft.dart';
import 'package:fleet_platform_mobile/features/tracking/domain/repositories/tracking_repository.dart';
import 'package:fleet_platform_mobile/features/trips/domain/repositories/trip_repository.dart';
import 'package:fleet_platform_mobile/features/home/domain/home_snapshot.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'fake_mfa_repository.dart';
import 'fake_auth_repository.dart';
import 'fake_commands.dart';
import 'fake_alerts_trips.dart';
import 'fake_fleet.dart';
import 'fake_incidents_theft.dart';
import 'fake_location.dart';
import 'fake_maintenance_zones.dart';
import 'fake_sessions.dart';

/// The app-wide services of a widget test, all in memory. Nothing reaches a server, a keystore or the disk.
class AppHarness {
  AppHarness({
    bool online = true,
    this.welcomeSeen = true,
    String language = 'ar',
  }) : connectivity = ConnectivityService(
         changes: const Stream<bool>.empty(),
         check: () async => _online,
         initial: online,
       ) {
    _online = online;
    preferences = MemoryAppPreferences(
      languageCode: language,
      welcomeSeen: welcomeSeen,
    );
  }

  static bool _online = true;

  final bool welcomeSeen;
  late final MemoryAppPreferences preferences;
  final MemoryCacheStore cache = MemoryCacheStore();
  final ConnectivityService connectivity;
  final FakeAuthRepository authRepository = FakeAuthRepository();
  final SessionEvents sessionEvents = SessionEvents();
  late final AuthController auth;
  FakeHomeRepository? home;
  final FakeVehicleRepository vehicles = FakeVehicleRepository();
  final FakeTrackingRepository tracking = FakeTrackingRepository();
  final FakeAlertRepository alerts = FakeAlertRepository();
  final FakeTripRepository trips = FakeTripRepository();
  final FakeIncidentRepository incidents = FakeIncidentRepository();
  final FakeTheftRepository theft = FakeTheftRepository();
  final FakeCommandRepository commands = FakeCommandRepository();
  final FakeMaintenanceRepository maintenance = FakeMaintenanceRepository();
  final FakeGeofenceRepository geofences = FakeGeofenceRepository();
  final FakeSessionRepository sessions = FakeSessionRepository();
  final FakeMfaRepository mfa = FakeMfaRepository();
  final FakeLocationService location = FakeLocationService();

  /// What «system» follows in a test.
  Brightness platformBrightness = Brightness.light;

  set online(bool value) {
    _online = value;
    connectivity.online.value = value;
  }

  /// Registers everything the screens look up with `Get.find`.
  void register() {
    Get.testMode = true;
    // No map tile is fetched in a test.
    MapView.showTiles = false;
    Get.put<VehicleRepository>(vehicles, permanent: true);
    Get.put<TrackingRepository>(tracking, permanent: true);
    Get.put<AlertRepository>(alerts, permanent: true);
    Get.put<TripRepository>(trips, permanent: true);
    Get.put<IncidentRepository>(incidents, permanent: true);
    Get.put<TheftRepository>(theft, permanent: true);
    Get.put<Reauthenticator>(theft, permanent: true);
    Get.put<CommandRepository>(commands, permanent: true);
    Get.put<MaintenanceRepository>(maintenance, permanent: true);
    Get.put<GeofenceRepository>(geofences, permanent: true);
    Get.put<SessionRepository>(sessions, permanent: true);
    Get.put<MfaRepository>(mfa, permanent: true);
    Get.put<LocationService>(location, permanent: true);
    // Even when a test fails before its own clean-up, the next one starts from nothing.
    addTearDown(() async {
      await Get.deleteAll(force: true);
      Get.reset();
    });
    Get.put<AppPreferences>(preferences, permanent: true);
    Get.put<CacheStore>(cache, permanent: true);
    Get.put<ConnectivityService>(connectivity, permanent: true);
    Get.put<LocaleController>(
      LocaleController(preferences: preferences),
      permanent: true,
    );
    // Light unless a test chooses otherwise; the palette is a global, so it is put back after each test.
    Get.put<ThemeController>(
      ThemeController(
        preferences: preferences,
        platformBrightness: () => platformBrightness,
      ),
      permanent: true,
    );
    addTearDown(() => AppColors.dark = false);
    Get.put<SessionEvents>(sessionEvents, permanent: true);
    Get.put<TokenStorage>(InMemoryTokenStorage(), permanent: true);
    Get.put<AuthRepository>(authRepository, permanent: true);
    auth = Get.put<AuthController>(AuthController(), permanent: true);
    final homeRepository = home;
    if (homeRepository != null) {
      Get.put<HomeRepository>(homeRepository, permanent: true);
    }
  }

  void signIn(AuthSession session) {
    authRepository.reloaded ??= session;
    auth.applySession(session);
  }

  /// The real app widget, starting at [route]. Its root binding finds the in-memory services already registered and
  /// leaves them in place. A route that needs arguments is opened with `Get.offAllNamed` after the first pump.
  Widget app({required String route}) => FleetApp(initialRoute: route);

  /// A tall phone screen (390 × 1400 logical pixels), so a whole page is built without scrolling.
  static void phoneScreen(WidgetTester tester) {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(390 * 3, 1400 * 3);
    addTearDown(tester.view.reset);
  }

  /// Unmounts the app and removes every GetX instance, so timers stop and the next test starts clean.
  static Future<void> dispose(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await Get.deleteAll(force: true);
    Get.reset();
  }
}

/// A [HomeRepository] scripted by the test.
class FakeHomeRepository implements HomeRepository {
  FakeHomeRepository(this.next);

  HomeSnapshot Function() next;
  int calls = 0;
  final List<bool> fullCalls = [];

  @override
  Future<HomeSnapshot> load({
    required AuthSession session,
    HomeSnapshot? previous,
    bool full = true,
  }) async {
    calls++;
    fullCalls.add(full);
    return next();
  }
}

AuthSession managerSession({
  String firstName = 'مازن',
  Set<String> permissions = const {},
}) {
  return AuthSession(
    user: AppUser(
      id: 'u1',
      companyId: '7',
      userType: 'TENANT',
      roles: const {'COMPANY_ADMIN'},
      permissions: permissions,
    ),
    profile: UserProfile(
      firstName: firstName,
      lastName: 'الشامي',
      phone: '+963955310804',
      email: 'mazen@example.com',
    ),
  );
}

/// The home of the design (M07): a theft in progress, alerts, maintenance and a document.
HomeSnapshot designSnapshot() {
  final now = DateTime.now().toUtc();
  return HomeSnapshot(
    firstName: 'مازن',
    companyName: 'نقليات الشام',
    counts: const {
      VehicleLiveStatus.moving: 19,
      VehicleLiveStatus.stopped: 8,
      VehicleLiveStatus.idle: 3,
      VehicleLiveStatus.offline: 5,
      VehicleLiveStatus.alert: 2,
      VehicleLiveStatus.stolen: 1,
    },
    banner: HomeIncidentBanner(
      incidentId: '91',
      theft: true,
      statusRaw: 'ESCALATED',
      vehiclePlate: '145-8890',
      vehicleName: 'شاحنة 11',
      detectedAt: now.subtract(const Duration(minutes: 37)),
    ),
    alerts: [
      HomeAlertItem(
        id: 'a1',
        code: 'GEOFENCE_FORBIDDEN',
        typeName: 'دخول منطقة ممنوعة',
        severity: 'HIGH',
        vehiclePlate: '668-2093',
        detectedAt: now,
      ),
    ],
    attention: [
      const HomeAttentionItem(
        kind: AttentionKind.maintenance,
        vehiclePlate: '145-8890',
        vehicleName: 'شاحنة 04',
        itemName: 'تغيير زيت',
        overdue: true,
        remainingKm: -620,
      ),
      HomeAttentionItem(
        kind: AttentionKind.document,
        vehiclePlate: 'فان 09',
        documentType: 'INSURANCE',
        remainingDays: 7,
        expiresAt: DateTime.utc(2026, 10, 6),
      ),
    ],
    openAlerts: 4,
    openIncidents: 3,
    overdueMaintenance: 2,
  );
}

/// The route the app is on.
String currentRoute() => Get.currentRoute;

const routes = (
  splash: AppRoutes.splash,
  welcome: AppRoutes.welcome,
  login: AppRoutes.login,
  forgot: AppRoutes.forgotPassword,
  home: AppRoutes.home,
);
