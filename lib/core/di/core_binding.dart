import 'package:get/get.dart';

import '../config/app_config.dart';
import '../location/location_service.dart';
import '../network/api_client.dart';
import '../network/dio_factory.dart';
import '../realtime/realtime_client.dart';
import '../realtime/realtime_transport.dart';
import '../session/session_events.dart';
import '../storage/token_storage.dart';

/// Core singletons: session events, token storage, the HTTP stack, the realtime link and the phone's location.
///
/// Everything is lazy, so an app that has no API configured still starts. The first use throws a configuration
/// `AppFailure`, which the controller surfaces as an error state. `Get.isRegistered` guards keep every singleton
/// registered once.
class CoreBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<SessionEvents>()) {
      Get.put<SessionEvents>(SessionEvents(), permanent: true);
    }
    if (!Get.isRegistered<TokenStorage>()) {
      Get.put<TokenStorage>(SecureTokenStorage(), permanent: true);
    }
    if (!Get.isRegistered<ApiNetwork>()) {
      Get.lazyPut<ApiNetwork>(
        () => ApiNetwork(
          baseUri: AppConfig.apiBaseUri(),
          tokens: Get.find<TokenStorage>(),
          sessionEvents: Get.find<SessionEvents>(),
          language: _language,
        ),
        fenix: true,
      );
    }
    if (!Get.isRegistered<ApiClient>()) {
      Get.lazyPut<ApiClient>(
        () => ApiClient(Get.find<ApiNetwork>().dio),
        fenix: true,
      );
    }
    if (!Get.isRegistered<RealtimeClient>()) {
      Get.lazyPut<RealtimeClient>(_buildRealtimeClient, fenix: true);
    }
    if (!Get.isRegistered<LocationService>()) {
      Get.lazyPut<LocationService>(
        () => const GeolocatorLocationService(),
        fenix: true,
      );
    }
  }

  /// The language of the server's error messages follows the app's language (Arabic by default).
  static String _language() => Get.locale?.languageCode == 'en' ? 'en' : 'ar';

  /// The access token goes in the handshake's `Authorization` header (REALTIME_CONTRACT §1). It is read at
  /// connection time, so a refreshed token is used on the next attempt. No token: no connection.
  static RealtimeClient _buildRealtimeClient() {
    final tokens = Get.find<TokenStorage>();
    final network = Get.find<ApiNetwork>();
    return RealtimeClient(
      resolveHandshake: () async {
        final current = await tokens.read();
        if (current == null) {
          return null;
        }
        return RealtimeHandshake(
          uri: AppConfig.realtimeUri(),
          headers: {'Authorization': 'Bearer ${current.accessToken}'},
        );
      },
      transportFactory: WebSocketRealtimeTransport.new,
      tokenRefresher: network.refresher,
    );
  }
}
