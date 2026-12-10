import 'package:get/get.dart';

import '../../../../core/network/api_client.dart';
import '../../../tracking/presentation/bindings/tracking_binding.dart';
import '../../data/datasources/vehicle_remote_data_source.dart';
import '../../data/repositories/vehicle_repository_impl.dart';
import '../../domain/repositories/vehicle_repository.dart';
import '../controllers/vehicle_details_controller.dart';
import '../controllers/vehicle_list_controller.dart';

/// Registers the fleet stack. Controllers are lazy: a screen gets a fresh one from `Get.find` or `Get.put` in its
/// route binding, and [VehicleDetailsController] is disposed with its route.
class VehicleBinding extends Bindings {
  @override
  void dependencies() {
    TrackingBinding().dependencies();
    if (!Get.isRegistered<VehicleRemoteDataSource>()) {
      Get.lazyPut<VehicleRemoteDataSource>(
        () => VehicleRemoteDataSource(Get.find<ApiClient>()),
        fenix: true,
      );
    }
    if (!Get.isRegistered<VehicleRepository>()) {
      Get.lazyPut<VehicleRepository>(
        () =>
            VehicleRepositoryImpl(remote: Get.find<VehicleRemoteDataSource>()),
        fenix: true,
      );
    }
    Get.lazyPut<VehicleListController>(VehicleListController.new);
    Get.lazyPut<VehicleDetailsController>(VehicleDetailsController.new);
  }
}
