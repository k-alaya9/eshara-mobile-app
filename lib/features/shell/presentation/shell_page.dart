import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/app_routes.dart';
import '../../../core/cache/cache_store.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/app_preferences.dart';
import '../../../core/storage/token_storage.dart';
import '../../theft/data/theft_repository_impl.dart';
import '../../theft/domain/theft.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../alerts/domain/repositories/alert_repository.dart';
import '../../alerts/presentation/controllers/alerts_feed_controller.dart';
import '../../alerts/presentation/pages/alerts_page.dart';
import '../../auth/presentation/controllers/auth_controller.dart';
import '../../commands/data/datasources/command_remote_data_source.dart';
import '../../commands/data/repositories/command_repository_impl.dart';
import '../../commands/domain/repositories/command_repository.dart';
import '../../maintenance/data/maintenance_repository_impl.dart';
import '../../maintenance/domain/maintenance.dart';
import '../../dashboard/domain/repositories/dashboard_repository.dart';
import '../../fleet/domain/repositories/vehicle_repository.dart';
import '../../fleet/presentation/controllers/fleet_controller.dart';
import '../../fleet/presentation/pages/live_map_page.dart';
import '../../fleet/presentation/pages/vehicles_page.dart';
import '../../home/data/home_repository.dart';
import '../../home/presentation/home_controller.dart';
import '../../home/presentation/home_page.dart';
import '../../incidents/domain/repositories/incident_repository.dart';
import '../../more/presentation/more_page.dart';
import '../../notifications/presentation/controllers/push_controller.dart';
import '../../offline_maps/presentation/offline_map_controller.dart';

/// The signed-in shell: bottom navigation (home, map, vehicles, alerts, more) and leaving to sign-in when the
/// session ends.
class ShellController extends GetxController {
  ShellController({
    AuthController? auth,
    CacheStore? cache,
    AppPreferences? preferences,
  }) : _injectedAuth = auth,
       _injectedCache = cache,
       _injectedPreferences = preferences;

  final AuthController? _injectedAuth;
  final CacheStore? _injectedCache;
  final AppPreferences? _injectedPreferences;

  AuthController get _auth => _injectedAuth ?? Get.find<AuthController>();
  CacheStore get _cache => _injectedCache ?? Get.find<CacheStore>();
  AppPreferences get _preferences =>
      _injectedPreferences ?? Get.find<AppPreferences>();

  final tab = 0.obs;
  Worker? _sessionWorker;

  @override
  void onInit() {
    super.onInit();
    _sessionWorker = ever<AuthStatus>(_auth.status, (status) {
      if (status == AuthStatus.unauthenticated) {
        unawaited(_leave());
      }
    });
    // Offline maps: the update check at start and once a day, and resuming a download the user started.
    if (Get.isRegistered<OfflineMapController>()) {
      unawaited(Get.find<OfflineMapController>().start());
    }
  }

  @override
  void onReady() {
    super.onReady();
    if (Get.isRegistered<PushController>()) {
      unawaited(Get.find<PushController>().homeOpened());
    }
  }

  @override
  void onClose() {
    _sessionWorker?.dispose();
    if (Get.isRegistered<OfflineMapController>()) {
      Get.find<OfflineMapController>().stop();
    }
    super.onClose();
  }

  /// The alerts tab's index; its feed polls only while it is shown.
  static const alertsTab = 3;

  void select(int index) {
    tab.value = index;
    if (Get.isRegistered<AlertsFeedController>()) {
      Get.find<AlertsFeedController>().setActive(index == alertsTab);
    }
  }

  /// S12 confirmed: the session ends on the server, and this user's cached data is removed (M07 rule 2).
  Future<void> signOut() async {
    await _cache.clear();
    await _preferences.setLastHomeKey(null);
    await _auth.signOut();
  }

  /// M26: every session of the account ends on the server first; the cached data goes only once it did.
  Future<void> signOutEverywhere() async {
    await _auth.signOutEverywhere();
    await _cache.clear();
    await _preferences.setLastHomeKey(null);
  }

  Future<void> _leave() async {
    final ended = _auth.endReason.value;
    if (ended != null) {
      // Another account may sign in next: nothing of this one stays on the device.
      await _cache.clear();
      await _preferences.setLastHomeKey(null);
    }
    await Get.offAllNamed<void>(
      AppRoutes.login,
      arguments: {LoginArgs.sessionEnded: ?ended},
    );
  }
}

class ShellBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<HomeRepository>()) {
      Get.lazyPut<HomeRepository>(
        () => HomeRepositoryImpl(
          dashboard: Get.find<DashboardRepository>(),
          alerts: Get.find<AlertRepository>(),
          incidents: Get.find<IncidentRepository>(),
          vehicles: Get.find<VehicleRepository>(),
          api: Get.find<ApiClient>(),
        ),
        fenix: true,
      );
    }
    if (!Get.isRegistered<TheftRepository>()) {
      Get.lazyPut<TheftRepository>(
        () => TheftRepositoryImpl(
          api: Get.find<ApiClient>(),
          tokens: Get.find<TokenStorage>(),
        ),
        fenix: true,
      );
    }
    if (!Get.isRegistered<Reauthenticator>()) {
      Get.lazyPut<Reauthenticator>(Get.find<TheftRepository>, fenix: true);
    }
    if (!Get.isRegistered<MaintenanceRepository>()) {
      Get.lazyPut<MaintenanceRepository>(
        () => MaintenanceRepositoryImpl(api: Get.find<ApiClient>()),
        fenix: true,
      );
    }
    if (!Get.isRegistered<CommandRepository>()) {
      Get.lazyPut<CommandRepository>(
        () => CommandRepositoryImpl(
          remote: CommandRemoteDataSource(Get.find<ApiClient>()),
        ),
        fenix: true,
      );
    }
    Get.lazyPut(ShellController.new);
    Get.lazyPut(HomeController.new);
    Get.lazyPut(FleetController.new);
    Get.lazyPut(VehicleBrowseController.new);
    Get.lazyPut(LiveMapController.new);
    Get.lazyPut(AlertsFeedController.new);
  }
}

class ShellPage extends GetView<ShellController> {
  const ShellPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // The badge is the user's unread alerts (M14 rule 4).
    final alerts = Get.find<AlertsFeedController>();
    return Obx(
      () => Scaffold(
        body: IndexedStack(
          index: controller.tab.value,
          children: [
            const HomePage(),
            const LiveMapPage(),
            const VehiclesPage(),
            const AlertsPage(),
            const MorePage(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: controller.tab.value,
          onDestinationSelected: controller.select,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home_rounded),
              label: l10n.navHome,
            ),
            NavigationDestination(
              icon: const Icon(Icons.map_outlined),
              selectedIcon: const Icon(Icons.map_rounded),
              label: l10n.navMap,
            ),
            NavigationDestination(
              icon: const Icon(Icons.directions_car_outlined),
              selectedIcon: const Icon(Icons.directions_car_rounded),
              label: l10n.navVehicles,
            ),
            NavigationDestination(
              icon: _AlertsIcon(count: alerts.unreadCount, selected: false),
              selectedIcon: _AlertsIcon(
                count: alerts.unreadCount,
                selected: true,
              ),
              label: l10n.navAlerts,
            ),
            NavigationDestination(
              icon: const Icon(Icons.menu_rounded),
              label: l10n.navMore,
            ),
          ],
        ),
      ),
    );
  }
}

class _AlertsIcon extends StatelessWidget {
  const _AlertsIcon({required this.count, required this.selected});

  final int count;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Badge(
      isLabelVisible: count > 0,
      backgroundColor: FeedbackColors.danger.solid,
      label: Text(count > 99 ? '99+' : '$count'),
      child: Icon(
        selected ? Icons.notifications : Icons.notifications_outlined,
      ),
    );
  }
}
