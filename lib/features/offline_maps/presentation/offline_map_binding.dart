import 'package:get/get.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/dio_factory.dart';
import '../data/map_remote_data_source.dart';
import '../data/resumable_downloader.dart';
import 'offline_map_controller.dart';

/// The offline maps service lives for the whole app: the map screens read its [OfflineMapController.base].
class OfflineMapBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<OfflineMapController>()) {
      Get.lazyPut<OfflineMapController>(
        () => OfflineMapController(
          remote: MapRemoteDataSource.lazy(Get.find<ApiClient>),
          downloader: ResumableDownloader.lazy(
            () => Get.find<ApiNetwork>().dio,
          ),
        ),
        fenix: true,
      );
    }
  }
}
