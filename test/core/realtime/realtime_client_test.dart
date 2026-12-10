import 'package:dio/dio.dart';
import 'package:fleet_platform_mobile/core/network/dio_factory.dart';
import 'package:fleet_platform_mobile/core/network/token_refresher.dart';
import 'package:fleet_platform_mobile/core/realtime/realtime_client.dart';
import 'package:fleet_platform_mobile/core/realtime/realtime_frame.dart';
import 'package:fleet_platform_mobile/core/session/session_events.dart';
import 'package:fleet_platform_mobile/core/storage/token_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_http_adapter.dart';
import '../../support/fake_realtime_transport.dart';

Future<void> _settle() => Future<void>.delayed(Duration.zero);

const _subscribe = '{"type":"subscribe"}';
const _connected = '{"type":"connected","sessionId":"s1"}';

String _position(
  String vehicleId, {
  String? eventId,
  String timestamp = '2026-10-05T10:00:05Z',
}) {
  final id = eventId == null ? '' : '"eventId":"$eventId",';
  return '{"type":"vehicle.location.updated",$id"vehicleId":"$vehicleId",'
      '"latitude":33.5,"longitude":36.2,"timestamp":"$timestamp"}';
}

void main() {
  group('frame parsing', () {
    test('location frames carry every field of the contract', () {
      final frame = RealtimeFrame.parse(
        '{"type":"vehicle.location.updated","eventId":"e1","vehicleId":42,"fleetId":5001,"driverId":55,'
        '"latitude":33.51,"longitude":36.27,"speed":12.5,"heading":125.0,"status":"MOVING","ignition":true,'
        '"timestamp":"2026-10-05T10:00:05Z"}',
      );
      expect(frame, isA<VehicleLocationFrame>());
      final location = frame! as VehicleLocationFrame;
      expect(location.vehicleId, '42');
      expect(location.eventId, 'e1');
      expect(location.fleetId, '5001');
      expect(location.driverId, '55');
      expect(location.latitude, 33.51);
      expect(location.speedKmh, 12.5);
      expect(location.heading, 125.0);
      expect(location.status, 'MOVING');
      expect(location.ignition, isTrue);
      expect(location.recordedAt, DateTime.utc(2026, 10, 5, 10, 0, 5));
    });

    test('a location frame with an impossible coordinate is ignored', () {
      expect(
        RealtimeFrame.parse(
          '{"type":"vehicle.location.updated","vehicleId":"1","latitude":200,"longitude":36}',
        ),
        isNull,
      );
    });

    test('control, error and dashboard frames are recognised; malformed frames are dropped', () {
      expect(RealtimeFrame.parse(_connected), isA<ConnectedFrame>());
      expect(RealtimeFrame.parse('{"type":"pong"}'), isA<PongFrame>());
      final error =
          RealtimeFrame.parse(
                '{"type":"error","code":"INVALID_SUBSCRIPTION","message":"x"}',
              )!
              as ErrorFrame;
      expect(error.code, 'INVALID_SUBSCRIPTION');
      final summary =
          RealtimeFrame.parse(
                '{"type":"dashboard.summary","period":"7d","summary":{"period":"7d"}}',
              )!
              as DashboardSummaryFrame;
      expect(summary.period, '7d');
      expect(summary.summary['period'], '7d');
      expect(
        RealtimeFrame.parse('{"type":"alert.raised"}'),
        isA<UnknownFrame>(),
      );
      expect(RealtimeFrame.parse('not json'), isNull);
      expect(RealtimeFrame.parse('[1,2]'), isNull);
    });
  });

  group('RealtimeClient', () {
    late List<FakeRealtimeTransport> sockets;
    late RealtimeClient client;
    late bool hasToken;
    late int refreshCalls;

    RealtimeClient build({FakeHttpAdapter? adapter}) {
      final tokens = InMemoryTokenStorage(
        const AuthTokens(accessToken: 'token', refreshToken: 'refresh'),
      );
      final refresher = ApiNetwork(
        baseUri: Uri.parse('https://gw.test'),
        tokens: tokens,
        sessionEvents: SessionEvents(),
        adapter:
            adapter ??
            FakeHttpAdapter((options, _) {
              refreshCalls++;
              return jsonResponse(200, {
                'accessToken': 'fresh',
                'refreshToken': 'refresh',
                'expiresIn': 900,
              });
            }),
      ).refresher;
      return RealtimeClient(
        resolveHandshake: () async {
          final current = await tokens.read();
          if (!hasToken || current == null) {
            return null;
          }
          return RealtimeHandshake(
            uri: Uri.parse('wss://gw.test/ws/realtime'),
            headers: {'Authorization': 'Bearer ${current.accessToken}'},
          );
        },
        transportFactory: () {
          final socket = FakeRealtimeTransport();
          sockets.add(socket);
          return socket;
        },
        tokenRefresher: refresher,
        backoff: (_) => Duration.zero,
      );
    }

    Future<void> waitFor(bool Function() done) async {
      for (var i = 0; i < 100 && !done(); i++) {
        await _settle();
      }
    }

    setUp(() {
      sockets = [];
      hasToken = true;
      refreshCalls = 0;
      client = build();
    });

    tearDown(() async {
      await client.dispose();
    });

    test(
      'the token goes in the Authorization header, never in the URL',
      () async {
        await client.start();

        final socket = sockets.single;
        expect(socket.headers['Authorization'], 'Bearer token');
        expect(socket.connectedTo.toString(), 'wss://gw.test/ws/realtime');
        expect(socket.connectedTo!.query, isEmpty);
      },
    );

    test(
      'start is idempotent, and subscribe is sent only after connected',
      () async {
        await client.start();
        await client.start();

        expect(sockets, hasLength(1));
        expect(sockets.single.sent, isEmpty);

        sockets.single.receive(_connected);
        await _settle();

        expect(client.state, RealtimeState.live);
        expect(sockets.single.sent, [_subscribe]);
      },
    );

    test('the dashboard feed is subscribed with the map and kept across reconnects', () async {
      client.subscribeDashboard(period: '7d');
      await client.start();
      sockets.single.receive(_connected);
      await _settle();

      expect(sockets.single.sent, [
        _subscribe,
        '{"type":"subscribe-dashboard","period":"7d"}',
      ]);

      final summaries = <String>[];
      final sub = client.dashboardSummaries.listen(
        (frame) => summaries.add(frame.period),
      );
      sockets.single.receive(
        '{"type":"dashboard.summary","period":"7d","summary":{}}',
      );
      await _settle();
      expect(summaries, ['7d']);
      await sub.cancel();
    });

    test('positions are delivered only for subscribed vehicles', () async {
      await client.start();
      client.subscribe(['1']);
      final received = <String>[];
      final sub = client.positions.listen(
        (frame) => received.add(frame.vehicleId),
      );

      sockets.single.receive(_position('1'));
      sockets.single.receive(_position('2'));
      await _settle();

      expect(received, ['1']);
      await sub.cancel();
    });

    test('a redelivered event and an older fix are dropped (snapshot after reconnect)', () async {
      await client.start();
      client.subscribe(['1']);
      final received = <String?>[];
      final sub = client.positions.listen(
        (frame) => received.add(frame.eventId),
      );

      sockets.single.receive(
        _position('1', eventId: 'a', timestamp: '2026-10-05T10:00:05Z'),
      );
      sockets.single.receive(
        _position('1', eventId: 'a', timestamp: '2026-10-05T10:00:05Z'),
      );
      sockets.single.receive(
        _position('1', eventId: 'b', timestamp: '2026-10-05T10:00:01Z'),
      );
      sockets.single.receive(
        _position('1', eventId: 'c', timestamp: '2026-10-05T10:00:09Z'),
      );
      await _settle();

      expect(received, ['a', 'c']);
      await sub.cancel();
    });

    test('error frames are reported and the connection stays open', () async {
      await client.start();
      final codes = <String?>[];
      final sub = client.errors.listen((frame) => codes.add(frame.code));
      sockets.single.receive(_connected);
      sockets.single.receive('{"type":"error","code":"FORBIDDEN"}');
      await _settle();

      expect(codes, ['FORBIDDEN']);
      expect(client.state, RealtimeState.live);
      expect(sockets, hasLength(1));
      await sub.cancel();
    });

    test('a dropped socket reconnects without a refresh and subscribes again after connected', () async {
      await client.start();
      client.subscribe(['1']);
      sockets.single.receive(_connected);
      await _settle();
      await sockets.single.drop(1006);
      await waitFor(() => sockets.length >= 2);

      expect(sockets, hasLength(2));
      expect(refreshCalls, 0);
      expect(sockets.last.sent, isEmpty);
      sockets.last.receive(_connected);
      await _settle();
      expect(sockets.last.sent, [_subscribe]);
      expect(client.subscribedVehicleIds, {'1'});
    });

    test(
      'close 1008 refreshes the token, then reconnects with the new one',
      () async {
        await client.start();
        await sockets.single.drop(RealtimeClient.closeAuthenticationInvalid);
        await waitFor(() => sockets.length >= 2);

        expect(refreshCalls, 1);
        expect(sockets.last.headers['Authorization'], 'Bearer fresh');
      },
    );

    test('a missing session stops the client instead of connecting', () async {
      hasToken = false;
      await client.start();

      expect(sockets, isEmpty);
      expect(client.state, RealtimeState.idle);
    });

    test('stop closes the socket and clears subscriptions', () async {
      await client.start();
      client.subscribe(['1']);
      await client.stop();

      expect(sockets.single.closed, isTrue);
      expect(client.subscribedVehicleIds, isEmpty);
      expect(client.state, RealtimeState.idle);
    });

    test('repeated connection failures end in offline', () async {
      final refusing = RealtimeClient(
        resolveHandshake: () async =>
            RealtimeHandshake(uri: Uri.parse('wss://gw.test/ws/realtime')),
        transportFactory: () {
          sockets.add(FakeRealtimeTransport(refuse: true));
          return sockets.last;
        },
        tokenRefresher: TokenRefresher(
          tokens: InMemoryTokenStorage(
            const AuthTokens(accessToken: 'a', refreshToken: 'b'),
          ),
          dio: Dio(BaseOptions(baseUrl: 'https://gw.test'))
            ..httpClientAdapter = FakeHttpAdapter((_, _) => jsonResponse(503)),
        ),
        backoff: (_) => Duration.zero,
      );
      addTearDown(refusing.dispose);

      await refusing.start();
      for (var i = 0; i < 500 && refusing.state != RealtimeState.offline; i++) {
        await _settle();
      }

      expect(refusing.state, RealtimeState.offline);
    });
  });
}
