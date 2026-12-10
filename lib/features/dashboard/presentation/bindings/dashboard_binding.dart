import 'package:get/get.dart';

import '../../../../core/network/api_client.dart';
import '../../data/repositories/dashboard_repository_impl.dart';
import '../../domain/repositories/dashboard_repository.dart';
import '../controllers/dashboard_controller.dart';
import '../controllers/maintenance_controller.dart';

/// Registers the dashboard and maintenance stacks. Maintenance reads live in the dashboard service and the report
/// service, so one repository serves both.
class DashboardBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<DashboardRepository>()) {
      Get.lazyPut<DashboardRepository>(
        () => DashboardRepositoryImpl(api: Get.find<ApiClient>()),
        fenix: true,
      );
    }
    Get.lazyPut<DashboardController>(DashboardController.new);
    Get.lazyPut<MaintenanceController>(MaintenanceController.new);
  }
}
