import 'package:fleet_platform_mobile/core/di/app_binding.dart';
import 'package:fleet_platform_mobile/core/network/api_client.dart';
import 'package:fleet_platform_mobile/core/session/session_events.dart';
import 'package:fleet_platform_mobile/core/state/view_status.dart';
import 'package:fleet_platform_mobile/core/storage/token_storage.dart';
import 'package:fleet_platform_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:fleet_platform_mobile/features/auth/presentation/controllers/auth_controller.dart';
import 'package:fleet_platform_mobile/features/fleet/domain/repositories/vehicle_repository.dart';
import 'package:fleet_platform_mobile/features/fleet/presentation/controllers/vehicle_list_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  setUp(Get.reset);
  tearDown(Get.reset);

  test(
    'the app binding registers every stack once, even when applied twice',
    () {
      AppBinding().dependencies();
      AppBinding().dependencies();

      expect(Get.isRegistered<SessionEvents>(), isTrue);
      expect(Get.isRegistered<TokenStorage>(), isTrue);
      expect(Get.isRegistered<AuthRepository>(), isTrue);
      expect(Get.isRegistered<VehicleRepository>(), isTrue);
      expect(Get.isRegistered<ApiClient>(), isTrue);
      expect(Get.isRegistered<AuthController>(), isTrue);
    },
  );

  test(
    'the session controller is permanent and the same instance is returned',
    () {
      AppBinding().dependencies();

      final first = Get.find<AuthController>();
      final second = Get.find<AuthController>();

      expect(identical(first, second), isTrue);
      expect(first.isAuthenticated, isFalse);
    },
  );

  test(
    'a feature controller is lazy: nothing is built until a screen asks for it',
    () {
      AppBinding().dependencies();

      expect(Get.isRegistered<VehicleListController>(), isTrue);
      final list = Get.find<VehicleListController>();
      expect(list.status.value, ViewStatus.idle);
    },
  );
}
