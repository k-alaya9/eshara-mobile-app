import 'package:get/get.dart';

import '../../../../core/network/api_client.dart';
import '../../data/datasources/command_remote_data_source.dart';
import '../../data/repositories/command_repository_impl.dart';
import '../../domain/repositories/command_repository.dart';
import '../controllers/vehicle_command_controller.dart';

class CommandBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<CommandRemoteDataSource>()) {
      Get.lazyPut<CommandRemoteDataSource>(
        () => CommandRemoteDataSource(Get.find<ApiClient>()),
        fenix: true,
      );
    }
    if (!Get.isRegistered<CommandRepository>()) {
      Get.lazyPut<CommandRepository>(
        () =>
            CommandRepositoryImpl(remote: Get.find<CommandRemoteDataSource>()),
        fenix: true,
      );
    }
    Get.lazyPut<VehicleCommandController>(VehicleCommandController.new);
  }
}
