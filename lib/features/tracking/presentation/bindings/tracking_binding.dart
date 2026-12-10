import 'package:get/get.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/realtime/realtime_client.dart';
import '../../data/datasources/tracking_remote_data_source.dart';
import '../../data/repositories/tracking_repository_impl.dart';
import '../../domain/repositories/tracking_repository.dart';
import '../controllers/live_tracking_controller.dart';

/// Registers the tracking stack. [LiveTrackingController] is lazy: a map screen creates it and disposes it with
/// its route, which also releases its socket listeners.
class TrackingBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<TrackingRemoteDataSource>()) {
      Get.lazyPut<TrackingRemoteDataSource>(
        () => TrackingRemoteDataSource(Get.find<ApiClient>()),
        fenix: true,
      );
    }
    if (!Get.isRegistered<TrackingRepository>()) {
      Get.lazyPut<TrackingRepository>(
        () => TrackingRepositoryImpl(
          remote: Get.find<TrackingRemoteDataSource>(),
          realtime: Get.find<RealtimeClient>(),
        ),
        fenix: true,
      );
    }
    Get.lazyPut<LiveTrackingController>(LiveTrackingController.new);
  }
}
