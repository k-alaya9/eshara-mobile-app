import 'package:get/get.dart';

import '../../features/alerts/presentation/bindings/alert_binding.dart';
import '../../features/auth/presentation/bindings/auth_binding.dart';
import '../../features/commands/presentation/bindings/command_binding.dart';
import '../../features/dashboard/presentation/bindings/dashboard_binding.dart';
import '../../features/fleet/presentation/bindings/vehicle_binding.dart';
import '../../features/geofences/presentation/bindings/geofence_binding.dart';
import '../../features/incidents/presentation/bindings/incident_binding.dart';
import '../../features/notifications/presentation/bindings/notification_binding.dart';
import '../../features/offline_maps/presentation/offline_map_binding.dart';
import '../../features/trips/presentation/bindings/trip_binding.dart';
import 'core_binding.dart';

/// The app's root binding, set as `initialBinding`. It registers in dependency order: core singletons first, then
/// the feature stacks. Feature controllers are lazy, so a screen gets its own instance from `Get.find` or from its
/// route binding.
class AppBinding extends Bindings {
  @override
  void dependencies() {
    CoreBinding().dependencies();
    AuthBinding().dependencies();
    VehicleBinding().dependencies();
    TripBinding().dependencies();
    AlertBinding().dependencies();
    IncidentBinding().dependencies();
    GeofenceBinding().dependencies();
    DashboardBinding().dependencies();
    CommandBinding().dependencies();
    NotificationBinding().dependencies();
    OfflineMapBinding().dependencies();
  }
}
