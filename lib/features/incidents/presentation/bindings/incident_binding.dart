import 'package:get/get.dart';

import '../../../../core/network/api_client.dart';
import '../../data/datasources/incident_remote_data_source.dart';
import '../../data/repositories/incident_repository_impl.dart';
import '../../domain/repositories/incident_repository.dart';
import '../controllers/incident_details_controller.dart';
import '../controllers/incident_queue_controller.dart';
import '../controllers/theft_response_controller.dart';

class IncidentBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<IncidentRemoteDataSource>()) {
      Get.lazyPut<IncidentRemoteDataSource>(
        () => IncidentRemoteDataSource(Get.find<ApiClient>()),
        fenix: true,
      );
    }
    if (!Get.isRegistered<IncidentRepository>()) {
      Get.lazyPut<IncidentRepository>(
        () => IncidentRepositoryImpl(
          remote: Get.find<IncidentRemoteDataSource>(),
        ),
        fenix: true,
      );
    }
    Get.lazyPut<IncidentQueueController>(IncidentQueueController.new);
    Get.lazyPut<IncidentDetailsController>(IncidentDetailsController.new);
    Get.lazyPut<TheftResponseController>(TheftResponseController.new);
  }
}
