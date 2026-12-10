import 'package:dio/dio.dart';
import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/features/incidents/data/datasources/incident_remote_data_source.dart';
import 'package:fleet_platform_mobile/features/incidents/data/repositories/incident_repository_impl.dart';
import 'package:fleet_platform_mobile/features/incidents/domain/entities/incident.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_http_adapter.dart';
import '../../support/test_api.dart';

IncidentRepositoryImpl _repository(FakeHttpAdapter adapter) {
  return IncidentRepositoryImpl(
    remote: IncidentRemoteDataSource(apiFor(adapter)),
  );
}

void main() {
  test('an action that needs approval returns waiting, not executed', () async {
    final adapter = FakeHttpAdapter(
      (_, _) => jsonResponse(202, {
        'executed': false,
        'approvalRequired': true,
        'incident': {
          'id': 'i1',
          'incidentType': 'UNAUTHORIZED_MOVEMENT',
          'status': 'ACTION_PENDING',
          'allowedActions': ['CONTACT_DRIVER', 'IMMOBILIZATION_REQUEST'],
        },
        'request': {
          'id': 'r1',
          'actionCode': 'IMMOBILIZATION_REQUEST',
          'status': 'PENDING',
          'requestedBy': 'u1',
        },
      }),
    );

    final result = await _repository(adapter).executeAction(
      'i1',
      actionCode: 'IMMOBILIZATION_REQUEST',
      description: 'Vehicle moving without authorization',
    );

    expect(result.executed, isFalse);
    expect(result.approvalRequired, isTrue);
    expect(result.request?.isPending, isTrue);
    expect(result.incident.status, IncidentStatus.actionPending);
    expect(result.incident.allowedActions, contains('CONTACT_DRIVER'));
    final sent = adapter.requests.single;
    expect(
      sent.extra['noAutoRetry'],
      isTrue,
      reason: 'incident actions are never replayed by the app',
    );
    expect(sent.data, {
      'actionCode': 'IMMOBILIZATION_REQUEST',
      'description': 'Vehicle moving without authorization',
    });
  });

  test('claiming an incident someone else holds surfaces the server code as a conflict', () async {
    final adapter = FakeHttpAdapter(
      (_, _) => jsonResponse(409, {
        'code': 'INCIDENT_ALREADY_CLAIMED',
        'message': 'Already claimed',
      }),
    );

    await expectLater(
      _repository(adapter).claimIncident('i1'),
      throwsA(
        isA<AppFailure>()
            .having((f) => f.kind, 'kind', FailureKind.conflict)
            .having((f) => f.code, 'code', 'INCIDENT_ALREADY_CLAIMED'),
      ),
    );
    expect(adapter.requests, hasLength(1));
  });

  test(
    'a timed-out action is reported as uncertain and is not repeated',
    () async {
      final adapter = FakeHttpAdapter((options, _) {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.receiveTimeout,
        );
      });

      final failure = await _repository(adapter)
          .executeAction('i1', actionCode: 'CONTACT_DRIVER')
          .then<AppFailure?>(
            (_) => null,
            onError: (Object error) => error as AppFailure,
          );

      expect(failure?.kind, FailureKind.timeout);
      expect(failure?.uncertain, isTrue);
      expect(adapter.requests, hasLength(1));
    },
  );

  test(
    'a false positive without a reason is refused before any request',
    () async {
      final adapter = FakeHttpAdapter(
        (_, _) => jsonResponse(200, {'id': 'i2', 'incidentType': 'THEFT'}),
      );

      await expectLater(
        _repository(adapter).markFalsePositive('i2', reason: '  '),
        throwsA(
          isA<AppFailure>().having(
            (f) => f.kind,
            'kind',
            FailureKind.validation,
          ),
        ),
      );
      expect(adapter.requests, isEmpty);
    },
  );

  test('an incident list maps the page and keeps unknown statuses', () async {
    final adapter = FakeHttpAdapter(
      (_, _) => jsonResponse(200, {
        'content': [
          {
            'id': 'i1',
            'incidentType': 'THEFT',
            'status': 'NEW',
            'claimedBy': null,
          },
          {
            'id': 'i2',
            'incidentType': 'TAMPER',
            'status': 'WAITING_FOR_CUSTOMER',
          },
        ],
        'number': 0,
        'size': 20,
        'totalElements': 2,
        'totalPages': 1,
      }),
    );

    final page = await _repository(adapter)
        .listIncidents(const IncidentQuery(claimed: false));

    expect(page.items.map((i) => i.status), [
      IncidentStatus.newIncident,
      IncidentStatus.unknown,
    ]);
    expect(page.items.last.statusRaw, 'WAITING_FOR_CUSTOMER');
    expect(page.items.first.isClaimed, isFalse);
    expect(adapter.requests.single.queryParameters['claimed'], false);
  });
}
