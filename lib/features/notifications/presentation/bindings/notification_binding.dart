import 'package:get/get.dart';

import '../../../../core/network/api_client.dart';
import '../../../alerts/presentation/bindings/alert_binding.dart';
import '../../data/push/push_messaging.dart';
import '../../data/repositories/notification_repository_impl.dart';
import '../../domain/repositories/notification_repository.dart';
import '../controllers/notification_controller.dart';
import '../controllers/push_controller.dart';

class NotificationBinding extends Bindings {
  @override
  void dependencies() {
    AlertBinding().dependencies();
    Get.lazyPut<NotificationController>(
      NotificationController.new,
      fenix: true,
    );
    if (!Get.isRegistered<NotificationRepository>()) {
      Get.lazyPut<NotificationRepository>(
        () => NotificationRepositoryImpl(Get.find<ApiClient>()),
        fenix: true,
      );
    }
    // `main` registers the channel only when Firebase started on a supported platform.
    if (Get.isRegistered<PushMessaging>() &&
        !Get.isRegistered<PushController>()) {
      Get.put<PushController>(PushController(), permanent: true);
    }
  }
}
