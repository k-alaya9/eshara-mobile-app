import 'package:get/get.dart';

import '../../../../core/network/api_client.dart';
import '../../data/datasources/alert_remote_data_source.dart';
import '../../data/repositories/alert_repository_impl.dart';
import '../../domain/repositories/alert_repository.dart';
import '../controllers/alert_details_controller.dart';
import '../controllers/alert_list_controller.dart';

class AlertBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<AlertRemoteDataSource>()) {
      Get.lazyPut<AlertRemoteDataSource>(
        () => AlertRemoteDataSource(Get.find<ApiClient>()),
        fenix: true,
      );
    }
    if (!Get.isRegistered<AlertRepository>()) {
      Get.lazyPut<AlertRepository>(
        () => AlertRepositoryImpl(remote: Get.find<AlertRemoteDataSource>()),
        fenix: true,
      );
    }
    Get.lazyPut<AlertListController>(AlertListController.new);
    Get.lazyPut<AlertDetailsController>(AlertDetailsController.new);
  }
}
