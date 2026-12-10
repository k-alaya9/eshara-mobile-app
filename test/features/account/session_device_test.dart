import 'package:fleet_platform_mobile/app/app_routes.dart';
import 'package:fleet_platform_mobile/core/device/session_device.dart';
import 'package:fleet_platform_mobile/core/storage/token_storage.dart';
import 'package:fleet_platform_mobile/features/account/data/session_repository_impl.dart';
import 'package:fleet_platform_mobile/features/account/domain/sessions.dart';
import 'package:fleet_platform_mobile/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:fleet_platform_mobile/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';
import '../../support/fake_http_adapter.dart';
import '../../support/test_api.dart';

class _Device implements SessionDeviceSource {
  _Device(this.fields);

  final Map<String, String> fields;

  @override
  Future<Map<String, String>> read() async => fields;
}

const _phone = {
  'platform': 'ANDROID',
  'manufacturer': 'Samsung',
  'model': 'SM-S918B',
  'osName': 'Android',
  'osVersion': '14',
  'appVersion': '1.4.2+57',
};

void main() {
  test('fields are trimmed, empty ones dropped, long ones cut to 64', () {
    expect(
      sessionDeviceFields({
        'platform': 'ANDROID',
        'model': '  SM-S918B ',
        'manufacturer': '   ',
        'osVersion': null,
        'appVersion': 'x' * 80,
      }),
      {'platform': 'ANDROID', 'model': 'SM-S918B', 'appVersion': 'x' * 64},
    );
  });

  test('device goes with every sign-in call, the code step too; nothing when it is unknown', () async {
    var call = 0;
    final adapter = FakeHttpAdapter((options, _) {
      if (options.path == '/auth/login') {
        call++;
        return call != 2
            ? jsonResponse(200, {
                'verificationRequired': true,
                'method': 'TOTP',
              })
            : jsonResponse(400, {'ErrorCode': 'AUTH-028'});
      }
      return jsonResponse(404);
    });
    final tokens = InMemoryTokenStorage();
    AuthRepositoryImpl repository(SessionDeviceSource device) =>
        AuthRepositoryImpl(
          remote: AuthRemoteDataSource(apiFor(adapter, tokens: tokens)),
          tokens: tokens,
          device: device,
        );

    final withDevice = repository(_Device(_phone));
    await withDevice.signIn(identifier: 'a@b.co', password: 'p');
    await expectLater(
      withDevice.signIn(
        identifier: 'a@b.co',
        password: 'p',
        verificationCode: '507261',
      ),
      throwsA(anything),
    );
    final bodies = [
      for (final r in adapter.requestsTo('/auth/login')) r.data as Map,
    ];
    expect(bodies[0]['device'], _phone);
    expect(bodies[1]['device'], _phone);
    expect(bodies[1]['verificationCode'], '507261');

    await repository(_Device(const {}))
        .signIn(identifier: 'a@b.co', password: 'p');
    expect(
      (adapter.requestsTo('/auth/login').last.data as Map).containsKey(
        'device',
      ),
      isFalse,
    );
  });

  test('sessions read device; null or all-null fields are no device', () async {
    final adapter = FakeHttpAdapter(
      (_, _) => jsonResponse(200, {
        'content': [
          {
            'sessionId': 's1',
            'userId': 'u1',
            'current': true,
            'device': {..._phone, 'browser': null, 'browserVersion': null},
          },
          {
            'sessionId': 's2',
            'userId': 'u1',
            'device': {
              'platform': 'WEB',
              'browser': 'Google Chrome',
              'browserVersion': '131.0.6778.86',
              'osName': 'Windows',
              'osVersion': '11',
            },
          },
          {'sessionId': 's3', 'userId': 'u1', 'device': null},
          {
            'sessionId': 's4',
            'userId': 'u1',
            'device': {'platform': null, 'model': null},
          },
        ],
        'page': 0,
        'size': 100,
        'totalElements': 4,
        'totalPages': 1,
        'first': true,
        'last': true,
      }),
    );
    final sessions = await SessionRepositoryImpl(api: apiFor(adapter))
        .ownSessions('u1');
    final byId = {for (final s in sessions) s.sessionId: s.device};

    expect(byId['s1']?.name, 'Samsung SM-S918B');
    expect(byId['s1']?.system, 'Android 14');
    expect(byId['s1']?.appVersion, '1.4.2+57');
    expect(byId['s2']?.isWeb, isTrue);
    expect(byId['s2']?.name, 'Google Chrome 131');
    expect(byId['s2']?.system, 'Windows 11');
    expect(byId['s3'], isNull);
    expect(byId['s4'], isNull);
    expect(
      const SessionDevice(
        platform: 'IOS',
        manufacturer: 'Apple',
        model: 'iPhone15,2',
      ).name,
      'iPhone15,2',
    );
  });

  testWidgets('the list names each device, and «unknown device» without one', (
    tester,
  ) async {
    final harness = AppHarness()..home = FakeHomeRepository(designSnapshot);
    harness.register();
    harness.signIn(managerSession());
    harness.sessions.sessions = [
      const AccountSession(
        sessionId: 's-here',
        userId: 'u1',
        current: true,
        device: SessionDevice(
          platform: 'ANDROID',
          manufacturer: 'Samsung',
          model: 'SM-S918B',
          osName: 'Android',
          osVersion: '14',
          appVersion: '1.4.2+57',
        ),
      ),
      const AccountSession(
        sessionId: 's-web',
        userId: 'u1',
        device: SessionDevice(
          platform: 'WEB',
          browser: 'Google Chrome',
          browserVersion: '131.0.6778.86',
          osName: 'Windows',
          osVersion: '11',
          appVersion: '2.0.0',
        ),
      ),
      const AccountSession(sessionId: 's-old', userId: 'u1'),
    ];
    AppHarness.phoneScreen(tester);
    await tester.pumpWidget(harness.app(route: AppRoutes.security));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('sessions.row.s-old')));

    expect(find.text('Samsung SM-S918B'), findsOneWidget);
    expect(find.text('Android 14 · التطبيق 1.4.2+57'), findsOneWidget);
    expect(find.text('Google Chrome 131'), findsOneWidget);
    // The web's version is not the app's.
    expect(find.text('Windows 11'), findsOneWidget);
    expect(find.text('جهاز غير معروف'), findsOneWidget);

    await AppHarness.dispose(tester);
  });
}
