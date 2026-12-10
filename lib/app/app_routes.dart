import 'package:get/get.dart';

import '../features/account/presentation/account_pages.dart';
import '../features/account/presentation/mfa_pages.dart';
import '../features/alerts/presentation/pages/alert_details_page.dart';
import '../features/alerts/presentation/pages/vehicle_alerts_page.dart';
import '../features/auth/presentation/pages/forgot_password_page.dart';
import '../features/auth/presentation/pages/login_page.dart';
import '../features/auth/presentation/pages/recovery_codes_page.dart';
import '../features/auth/presentation/pages/totp_setup_page.dart';
import '../features/auth/presentation/pages/verify_code_page.dart';
import '../features/commands/presentation/vehicle_commands/commands_pages.dart';
import '../features/fleet/presentation/pages/vehicle_details_page.dart';
import '../features/geofences/presentation/vehicle_zones/vehicle_zones_page.dart';
import '../features/incidents/presentation/customer/incident_pages.dart';
import '../features/maintenance/presentation/maintenance_page.dart';
import '../features/notifications/presentation/pages/notification_settings_page.dart';
import '../features/notifications/presentation/pages/notifications_page.dart';
import '../features/offline_maps/presentation/offline_maps_page.dart';
import '../features/shell/presentation/shell_page.dart';
import '../features/start/presentation/splash_page.dart';
import '../features/start/presentation/welcome_page.dart';
import '../features/theft/presentation/theft_pages.dart';
import '../features/trips/presentation/pages/trip_route_page.dart';
import '../features/trips/presentation/pages/vehicle_trips_page.dart';

/// Named routes of the app (mobile specs, «Route المقترح»).
abstract final class AppRoutes {
  static const splash = '/splash';
  static const welcome = '/welcome';
  static const login = '/login';

  /// M04: the e-mailed code of the second sign-in step. Opened over the sign-in form, which keeps its controller.
  static const verifyCode = '/login/verify';

  /// An admin without an authenticator app links one during sign-in (`method: TOTP_SETUP`). Over the sign-in form.
  static const totpSetup = '/login/authenticator';

  /// The ten recovery codes, shown once after a link. The argument is a `RecoveryCodesArgs`.
  static const recoveryCodes = '/recovery-codes';
  static const forgotPassword = '/forgot-password';

  /// The signed-in shell with the bottom navigation; home is its first tab.
  static const home = '/home';

  /// M10, over the shell. The argument is the vehicle id.
  static const vehicleDetails = '/vehicle';

  /// M15. The argument is the alert id.
  static const alertDetails = '/alert';

  /// The alerts of one vehicle (M10 «التنبيهات»). The argument is the vehicle id.
  static const vehicleAlerts = '/vehicle/alerts';

  /// M12. The argument is the vehicle id.
  static const trips = '/trips';

  /// M13. The argument is the `Trip`.
  static const tripRoute = '/trip';

  /// M17.
  static const incidents = '/incidents';

  /// M18. The argument is the incident id.
  static const incident = '/incident';

  /// M19. The argument is the vehicle id.
  static const theftActive = '/theft';

  /// M20. The argument is the vehicle id.
  static const commands = '/commands';

  /// M21. The argument, when given, is the `MaintenanceStage` tab to open.
  static const maintenance = '/maintenance';

  /// M11. The argument is the vehicle id.
  static const zones = '/zones';

  /// M23.
  static const profile = '/profile';

  /// M24.
  static const settings = '/settings';

  /// M25.
  static const notificationSettings = '/settings/notifications';

  /// The notification centre (the bell): `/me/notifications`.
  static const notifications = '/notifications';

  /// M26 (change password).
  static const security = '/settings/security';

  /// Linking an authenticator app (or a new phone) from the security settings. Opened over [security], whose
  /// `MfaController` it uses.
  static const mfaSetup = '/settings/security/authenticator';

  /// M27.
  static const about = '/about';

  /// Offline maps (maps guide 2026-11-17): download, update and delete the country maps.
  static const offlineMaps = '/settings/maps';
}

/// Arguments of [AppRoutes.login].
abstract final class LoginArgs {
  /// A `SessionEndReason`: the session ended on the server, so the S14 sheet opens over the form.
  static const sessionEnded = 'sessionEnded';

  /// True after a successful password reset: a confirmation is shown above the form.
  static const passwordReset = 'passwordReset';
}

final List<GetPage<dynamic>> appPages = [
  GetPage(
    name: AppRoutes.splash,
    page: () => const SplashPage(),
    binding: SplashBinding(),
  ),
  GetPage(
    name: AppRoutes.welcome,
    page: () => const WelcomePage(),
    binding: WelcomeBinding(),
  ),
  GetPage(
    name: AppRoutes.login,
    page: () => const LoginPage(),
    binding: LoginBinding(),
  ),
  GetPage(name: AppRoutes.verifyCode, page: () => const VerifyCodePage()),
  GetPage(name: AppRoutes.totpSetup, page: () => const TotpSetupPage()),
  GetPage(name: AppRoutes.recoveryCodes, page: () => const RecoveryCodesPage()),
  GetPage(
    name: AppRoutes.forgotPassword,
    page: () => const ForgotPasswordPage(),
    binding: ForgotPasswordBinding(),
  ),
  GetPage(
    name: AppRoutes.home,
    page: () => const ShellPage(),
    binding: ShellBinding(),
  ),
  GetPage(
    name: AppRoutes.vehicleDetails,
    page: () => const VehicleDetailsPage(),
    binding: VehicleDetailsBinding(),
  ),
  GetPage(
    name: AppRoutes.alertDetails,
    page: () => const AlertDetailsPage(),
    binding: AlertDetailsBinding(),
  ),
  GetPage(
    name: AppRoutes.vehicleAlerts,
    page: () => const VehicleAlertsPage(),
    binding: VehicleAlertsBinding(),
  ),
  GetPage(
    name: AppRoutes.trips,
    page: () => const VehicleTripsPage(),
    binding: VehicleTripsBinding(),
  ),
  GetPage(
    name: AppRoutes.tripRoute,
    page: () => const TripRoutePage(),
    binding: TripRouteBinding(),
  ),
  GetPage(
    name: AppRoutes.incidents,
    page: () => const IncidentsPage(),
    binding: IncidentsBinding(),
  ),
  GetPage(
    name: AppRoutes.incident,
    page: () => const IncidentPage(),
    binding: IncidentBinding(),
  ),
  GetPage(
    name: AppRoutes.theftActive,
    page: () => const TheftActivePage(),
    binding: TheftActiveBinding(),
  ),
  GetPage(
    name: AppRoutes.commands,
    page: () => const VehicleCommandsPage(),
    binding: VehicleCommandsBinding(),
  ),
  GetPage(
    name: AppRoutes.maintenance,
    page: () => const MaintenancePage(),
    binding: MaintenanceBinding(),
  ),
  GetPage(
    name: AppRoutes.zones,
    page: () => const VehicleZonesPage(),
    binding: VehicleZonesBinding(),
  ),
  GetPage(
    name: AppRoutes.profile,
    page: () => const ProfilePage(),
    binding: ProfileBinding(),
  ),
  GetPage(name: AppRoutes.settings, page: () => const SettingsPage()),
  GetPage(
    name: AppRoutes.notifications,
    page: () => const NotificationsPage(),
    binding: NotificationsInboxBinding(),
  ),
  GetPage(
    name: AppRoutes.notificationSettings,
    page: () => const NotificationSettingsPage(),
    binding: NotificationSettingsBinding(),
  ),
  GetPage(
    name: AppRoutes.security,
    page: () => const SecurityPage(),
    binding: SecurityBinding(),
  ),
  GetPage(name: AppRoutes.mfaSetup, page: () => const MfaSetupPage()),
  GetPage(name: AppRoutes.about, page: () => const AboutPage()),
  GetPage(name: AppRoutes.offlineMaps, page: () => const OfflineMapsPage()),
];
