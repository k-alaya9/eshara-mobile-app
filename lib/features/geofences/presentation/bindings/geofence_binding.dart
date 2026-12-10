import 'package:get/get.dart';

import '../../../../core/network/api_client.dart';
import '../../data/datasources/geofence_remote_data_source.dart';
import '../../data/repositories/geofence_repository_impl.dart';
import '../../domain/repositories/geofence_repository.dart';
import '../controllers/geofence_controllers.dart';

class GeofenceBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<GeofenceRemoteDataSource>()) {
      Get.lazyPut<GeofenceRemoteDataSource>(
        () => GeofenceRemoteDataSource(Get.find<ApiClient>()),
        fenix: true,
      );
    }
    if (!Get.isRegistered<GeofenceRepository>()) {
      Get.lazyPut<GeofenceRepository>(
        () => GeofenceRepositoryImpl(
          remote: Get.find<GeofenceRemoteDataSource>(),
        ),
        fenix: true,
      );
    }
    Get.lazyPut<GeofenceListController>(GeofenceListController.new);
    Get.lazyPut<GeofenceDetailsController>(GeofenceDetailsController.new);
  }
}
