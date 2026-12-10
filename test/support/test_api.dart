import 'package:fleet_platform_mobile/core/network/api_client.dart';
import 'package:fleet_platform_mobile/core/network/dio_factory.dart';
import 'package:fleet_platform_mobile/core/session/session_events.dart';
import 'package:fleet_platform_mobile/core/storage/token_storage.dart';

import 'fake_http_adapter.dart';

/// An [ApiClient] whose every request goes to [adapter]. The default session has tokens, so calls are authenticated.
ApiClient apiFor(FakeHttpAdapter adapter, {InMemoryTokenStorage? tokens}) {
  return ApiClient(
    ApiNetwork(
      baseUri: Uri.parse('https://gw.test'),
      tokens:
          tokens ??
          InMemoryTokenStorage(
            const AuthTokens(accessToken: 'token', refreshToken: 'refresh'),
          ),
      sessionEvents: SessionEvents(),
      adapter: adapter,
    ).dio,
  );
}
