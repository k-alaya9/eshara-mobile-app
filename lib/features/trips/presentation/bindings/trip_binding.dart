import 'package:get/get.dart';

import '../../../../core/network/api_client.dart';
import '../../data/datasources/trip_remote_data_source.dart';
import '../../data/repositories/trip_repository_impl.dart';
import '../../domain/repositories/trip_repository.dart';
import '../controllers/trip_details_controller.dart';
import '../controllers/trip_list_controller.dart';

class TripBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<TripRemoteDataSource>()) {
      Get.lazyPut<TripRemoteDataSource>(
        () => TripRemoteDataSource(Get.find<ApiClient>()),
        fenix: true,
      );
    }
    if (!Get.isRegistered<TripRepository>()) {
      Get.lazyPut<TripRepository>(
        () => TripRepositoryImpl(remote: Get.find<TripRemoteDataSource>()),
        fenix: true,
      );
    }
    Get.lazyPut<TripListController>(TripListController.new);
    Get.lazyPut<TripDetailsController>(TripDetailsController.new);
  }
}
