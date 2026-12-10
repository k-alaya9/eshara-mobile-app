import 'package:fleet_platform_mobile/core/config/app_config.dart';
import 'package:fleet_platform_mobile/core/network/api_client.dart';
import 'package:fleet_platform_mobile/core/network/api_endpoints.dart';
import 'package:fleet_platform_mobile/core/network/dio_factory.dart';
import 'package:fleet_platform_mobile/core/session/session_events.dart';
import 'package:fleet_platform_mobile/core/storage/token_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_http_adapter.dart';

const _gateway = 'http://173.208.151.104:8080';

/// The final URL of each endpoint for a base URL (INTEGRATION_CONTRACT §1): the Gateway on 8080 at its root, and a
/// base with a path prefix, which must appear exactly once.
void main() {
  Future<List<String>> urlsFor(String configured) async {
    final base = AppConfig.resolveServiceUri(
      configured,
      name: 'API_BASE_URL',
      cleartextHosts: {'173.208.151.104'},
    );
    final adapter = FakeHttpAdapter((_, _) => jsonResponse(200, {}));
    final client = ApiClient(
      ApiNetwork(
        baseUri: base,
        tokens: InMemoryTokenStorage(),
        sessionEvents: SessionEvents(),
        adapter: adapter,
      ).dio,
    );

    await client.get(ApiEndpoints.gatewayHealth);
    await client.post(ApiEndpoints.login, body: {'loginType': 'EMAIL'});
    await client.get(ApiEndpoints.myPermissions);
    await client.get(ApiEndpoints.vehicles, query: {'page': 0, 'size': 20});
    await client.get(ApiEndpoints.vehicle('7'));
    await client.get(ApiEndpoints.vehicleStatus('7'));
    await client.get(ApiEndpoints.vehicleMaintenancePlans('7'));
    await client.get(ApiEndpoints.trackingVehicle('7'));
    await client.get(ApiEndpoints.trips);
    await client.get(ApiEndpoints.reportTrips);
    await client.get(ApiEndpoints.alertOccurrences);
    await client.get(ApiEndpoints.incidents);
    await client.get(ApiEndpoints.geofences);
    await client.get(ApiEndpoints.dashboardSummary, query: {'period': 'today'});
    await client.get(ApiEndpoints.dashboardMaintenanceSummary);
    await client.get(ApiEndpoints.commandTypes);
    await client.get(ApiEndpoints.vehicle('a b/c'));
    return adapter.requests.map((r) => r.uri.toString()).toList();
  }

  const paths = [
    '/actuator/health',
    '/auth/login',
    '/authentication/api/v1/me/permissions',
    '/fleet-service/api/v1/vehicles?page=0&size=20',
    '/fleet-service/api/v1/vehicles/7',
    '/fleet-service/api/v1/vehicles/7/status',
    '/fleet-service/api/v1/vehicles/7/maintenance-plans',
    '/tracking-service/tracking/vehicle/7',
    '/trip-service/trips',
    '/reports/api/v1/reports/trips',
    '/alert-engine/api/v1/alert-occurrences',
    '/incident-provider/api/v1/incidents',
    '/geofences-service/api/v1/geofences',
    '/dashboard/api/v1/dashboard/summary?period=today',
    '/dashboard/api/v1/dashboard/maintenance/summary',
    '/command-service/api/v1/command-types',
    '/fleet-service/api/v1/vehicles/a%20b%2Fc',
  ];

  for (final configured in [_gateway, '$_gateway/']) {
    test('"$configured" resolves each endpoint at the Gateway root', () async {
      expect(await urlsFor(configured), [
        for (final path in paths) '$_gateway$path',
      ]);
    });
  }

  test('a base with a path prefix keeps it exactly once', () async {
    final urls = await urlsFor('http://173.208.151.104:8080/api/');
    expect(urls, [
      for (final path in paths) 'http://173.208.151.104:8080/api$path',
    ]);
    for (final url in urls) {
      expect(url, isNot(contains('/api/api/')));
    }
  });

  test('the realtime socket of the Gateway is ws://…:8080/ws/realtime', () {
    final base = AppConfig.resolveServiceUri(
      _gateway,
      name: 'API_BASE_URL',
      cleartextHosts: {'173.208.151.104'},
    );

    expect(
      AppConfig.realtimeUriFor(base).toString(),
      'ws://173.208.151.104:8080/ws/realtime',
    );
  });
}
