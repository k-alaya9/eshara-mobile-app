import 'package:dio/dio.dart';
import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/features/commands/data/datasources/command_remote_data_source.dart';
import 'package:fleet_platform_mobile/features/commands/data/repositories/command_repository_impl.dart';
import 'package:fleet_platform_mobile/features/commands/domain/entities/vehicle_command.dart';
import 'package:fleet_platform_mobile/features/commands/presentation/controllers/vehicle_command_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_http_adapter.dart';
import '../../support/test_api.dart';

const _request = CommandRequest(
  commandType: 'ENGINE_STOP',
  reason: 'vehicle reported stolen',
);

Map<String, Object?> _accepted() => {
  'id': 'c1',
  'vehicleId': '7',
  'commandType': 'ENGINE_STOP',
  'status': 'PENDING_APPROVAL',
};

VehicleCommandController _controller(
  FakeHttpAdapter adapter,
  List<String> keys,
) {
  final repository = CommandRepositoryImpl(
    remote: CommandRemoteDataSource(apiFor(adapter)),
  );
  return VehicleCommandController(
    repository: repository,
    generateKey: () => keys.removeAt(0),
  );
}

void main() {
  test(
    'a timeout leaves the submission uncertain and sends nothing automatically',
    () async {
      final adapter = FakeHttpAdapter((options, index) {
        if (index == 0) {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.receiveTimeout,
          );
        }
        return jsonResponse(202, _accepted());
      });
      final controller = _controller(adapter, ['key-1', 'key-2']);

      final sent = await controller.requestCommand(
        vehicleId: '7',
        request: _request,
      );

      expect(sent, isFalse);
      expect(controller.submission.value, CommandSubmissionStatus.uncertain);
      expect(controller.pendingKey, 'key-1');
      expect(
        adapter.requests,
        hasLength(1),
        reason: 'the app must not retry a sensitive command',
      );
    },
  );

  test('while the outcome is unknown, another command is refused until the user resends or discards', () async {
    final adapter = FakeHttpAdapter((options, index) {
      if (index == 0) {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.sendTimeout,
        );
      }
      return jsonResponse(202, _accepted());
    });
    final controller = _controller(adapter, ['key-1', 'key-2']);
    await controller.requestCommand(vehicleId: '7', request: _request);

    final other = await controller.requestCommand(
      vehicleId: '7',
      request: const CommandRequest(
        commandType: 'LOCATION_REQUEST',
        reason: 'check position',
      ),
    );

    expect(other, isFalse);
    expect(adapter.requests, hasLength(1));
    expect(controller.failure.value?.kind, FailureKind.conflict);
  });

  test(
    'a deliberate resend reuses the same Idempotency-Key and succeeds',
    () async {
      final adapter = FakeHttpAdapter((options, index) {
        if (index == 0) {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.receiveTimeout,
          );
        }
        return jsonResponse(202, _accepted());
      });
      final controller = _controller(adapter, ['key-1', 'key-2']);
      await controller.requestCommand(vehicleId: '7', request: _request);

      final resent = await controller.resendPending();

      expect(resent, isTrue);
      expect(controller.submission.value, CommandSubmissionStatus.sent);
      expect(
        controller.lastCommand.value?.status,
        CommandStatus.pendingApproval,
      );
      expect(adapter.requests.map((r) => r.headers['Idempotency-Key']), [
        'key-1',
        'key-1',
      ]);
      expect(controller.pendingKey, isNull);
    },
  );

  test('a definitive refusal clears the pending submission, so the next attempt gets a new key', () async {
    final adapter = FakeHttpAdapter((options, index) {
      if (index == 0) {
        return jsonResponse(422, {
          'code': 'ACTION_NOT_ALLOWED',
          'message': 'Not supported',
        });
      }
      return jsonResponse(202, _accepted());
    });
    final controller = _controller(adapter, ['key-1', 'key-2']);

    final first = await controller.requestCommand(
      vehicleId: '7',
      request: _request,
    );
    expect(first, isFalse);
    expect(controller.submission.value, CommandSubmissionStatus.failed);
    expect(controller.pendingKey, isNull);

    final second = await controller.requestCommand(
      vehicleId: '7',
      request: _request,
    );
    expect(second, isTrue);
    expect(adapter.requests.last.headers['Idempotency-Key'], 'key-2');
  });

  test('a second press while a submission is in flight is ignored', () async {
    final adapter = FakeHttpAdapter((options, index) async {
      await Future<void>.delayed(const Duration(milliseconds: 10));
      return jsonResponse(202, _accepted());
    });
    final controller = _controller(adapter, ['key-1', 'key-2']);

    final first = controller.requestCommand(vehicleId: '7', request: _request);
    final second = await controller.requestCommand(
      vehicleId: '7',
      request: _request,
    );

    expect(second, isFalse);
    expect(await first, isTrue);
    expect(adapter.requests, hasLength(1));
  });

  test('a reason is required before anything is sent', () async {
    final adapter = FakeHttpAdapter((_, _) => jsonResponse(202, _accepted()));
    final controller = _controller(adapter, ['key-1']);

    final sent = await controller.requestCommand(
      vehicleId: '7',
      request: const CommandRequest(commandType: 'ENGINE_STOP', reason: '   '),
    );

    expect(sent, isFalse);
    expect(controller.failure.value?.kind, FailureKind.validation);
    expect(adapter.requests, isEmpty);
  });
}
