import 'package:fleet_platform_mobile/core/config/app_config.dart';
import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:flutter_test/flutter_test.dart';

const _gatewayHost = '173.208.151.104';
const _gateway = 'http://$_gatewayHost:8080/';

void main() {
  group('gateway base URL', () {
    test(
      'a trailing slash is removed, so paths join to the base exactly once',
      () {
        final base = AppConfig.resolveServiceUri(
          _gateway,
          name: 'API_BASE_URL',
          cleartextHosts: {_gatewayHost},
        );

        expect(base.toString(), 'http://$_gatewayHost:8080');
        expect(
          AppConfig.resolveServiceUri(
            'http://$_gatewayHost:8080',
            name: 'API_BASE_URL',
            cleartextHosts: {_gatewayHost},
          ),
          base,
          reason: 'with or without the trailing slash, the same base',
        );
      },
    );

    test('plain HTTP to a host that is not listed is refused', () {
      expect(
        () => AppConfig.resolveServiceUri(_gateway, name: 'API_BASE_URL'),
        throwsA(
          isA<AppFailure>()
              .having((f) => f.kind, 'kind', FailureKind.configuration)
              .having(
                (f) => f.message,
                'message',
                contains('API_CLEARTEXT_HOSTS'),
              ),
        ),
      );
    });

    test('plain HTTP is allowed for an explicitly listed host outside release builds', () {
      expect(
        AppConfig.resolveServiceUri(
          _gateway,
          name: 'API_BASE_URL',
          cleartextHosts: {_gatewayHost},
        ).scheme,
        'http',
      );
    });

    test('a listed host is still refused in release builds', () {
      expect(
        () => AppConfig.resolveServiceUri(
          _gateway,
          name: 'API_BASE_URL',
          cleartextHosts: {_gatewayHost},
          releaseMode: true,
        ),
        throwsA(
          isA<AppFailure>().having(
            (f) => f.message,
            'message',
            contains('HTTPS in release'),
          ),
        ),
      );
    });

    test('loopback hosts may use plain HTTP outside release builds', () {
      expect(
        AppConfig.resolveServiceUri(
          'http://localhost:8080',
          name: 'API_BASE_URL',
        ).host,
        'localhost',
      );
    });

    test('HTTPS is always accepted, even in release builds', () {
      expect(
        AppConfig.resolveServiceUri(
          'https://gateway.example.com/gw/',
          name: 'API_BASE_URL',
          releaseMode: true,
        ).toString(),
        'https://gateway.example.com/gw',
      );
    });

    test('a query string in the base is refused, so credentials cannot leak into it', () {
      expect(
        () => AppConfig.resolveServiceUri(
          'https://gateway.example.com/gw?token=x',
          name: 'API_BASE_URL',
        ),
        throwsA(isA<AppFailure>()),
      );
    });

    test('a comma-separated allowlist is trimmed and lower-cased', () {
      expect(AppConfig.parseHostList(' 173.208.151.104 ,Dev.Example.com,, '), {
        '173.208.151.104',
        'dev.example.com',
      });
    });
  });

  group('realtime URL', () {
    test('is <gateway>/ws/realtime with the websocket scheme', () {
      final base = AppConfig.resolveServiceUri(
        _gateway,
        name: 'API_BASE_URL',
        cleartextHosts: {_gatewayHost},
      );

      expect(
        AppConfig.realtimeUriFor(base).toString(),
        'ws://$_gatewayHost:8080/ws/realtime',
      );
    });

    test('uses wss when the gateway is HTTPS', () {
      final base = AppConfig.resolveServiceUri(
        'https://gateway.example.com/gw',
        name: 'API_BASE_URL',
      );

      expect(
        AppConfig.realtimeUriFor(base).toString(),
        'wss://gateway.example.com/gw/ws/realtime',
      );
    });

    test(
      'a gateway served from the root has the realtime path at the root',
      () {
        final base = AppConfig.resolveServiceUri(
          'https://gateway.example.com',
          name: 'API_BASE_URL',
        );

        expect(AppConfig.realtimeUriFor(base).path, '/ws/realtime');
      },
    );
  });

  test(
    'without --dart-define the gateway is unset and no client can be built',
    () {
      if (AppConfig.apiBaseUrl.isNotEmpty) {
        markTestSkipped('API_BASE_URL is defined for this run');
        return;
      }
      expect(
        AppConfig.apiBaseUri,
        throwsA(
          isA<AppFailure>()
              .having((f) => f.kind, 'kind', FailureKind.configuration)
              .having((f) => f.message, 'message', contains('API_BASE_URL')),
        ),
      );
    },
  );

  test('the realtime and keep-alive timings match the web client', () {
    expect(AppConfig.realtimeHeartbeat, const Duration(seconds: 25));
    expect(
      AppConfig.realtimeSilenceLimit,
      greaterThan(AppConfig.realtimeHeartbeat),
    );
    expect(AppConfig.realtimeMaxFailures, greaterThan(0));
  });
}
