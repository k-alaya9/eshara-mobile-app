import 'package:get/get.dart';

import '../../../../core/device/session_device.dart';
import '../../../../core/network/api_client.dart';
import '../../data/datasources/auth_remote_data_source.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/repositories/auth_repository.dart';
import '../controllers/account_controller.dart';
import '../controllers/auth_controller.dart';

/// Registers the authentication stack. [AuthController] is permanent (one per app); the rest is lazy.
class AuthBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<AuthRemoteDataSource>()) {
      Get.lazyPut<AuthRemoteDataSource>(
        () => AuthRemoteDataSource(Get.find<ApiClient>()),
        fenix: true,
      );
    }
    if (!Get.isRegistered<AuthRepository>()) {
      Get.lazyPut<AuthRepository>(
        () => AuthRepositoryImpl(
          remote: Get.find<AuthRemoteDataSource>(),
          tokens: Get.find(),
          device: PlatformSessionDevice(),
        ),
        fenix: true,
      );
    }
    if (!Get.isRegistered<AuthController>()) {
      Get.put<AuthController>(AuthController(), permanent: true);
    }
    if (!Get.isRegistered<AccountController>()) {
      Get.lazyPut<AccountController>(AccountController.new);
    }
  }
}
