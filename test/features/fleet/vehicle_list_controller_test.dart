import 'dart:async';

import 'package:fleet_platform_mobile/core/errors/app_failure.dart';
import 'package:fleet_platform_mobile/core/network/json_reader.dart';
import 'package:fleet_platform_mobile/core/state/view_status.dart';
import 'package:fleet_platform_mobile/features/fleet/domain/entities/vehicle.dart';
import 'package:fleet_platform_mobile/features/fleet/domain/repositories/vehicle_repository.dart';
import 'package:fleet_platform_mobile/features/fleet/presentation/controllers/vehicle_list_controller.dart';
import 'package:fleet_platform_mobile/features/tracking/domain/entities/vehicle_location.dart';
import 'package:flutter_test/flutter_test.dart';

Vehicle _vehicle(String id) => Vehicle(
  id: id,
  plate: 'DM-$id',
  lifecycle: VehicleLifecycle.active,
  trackingStatus: TrackingStatus.stopped,
);

/// Answers each search from a queue of completers, so a test decides which response arrives first.
class ScriptedVehicleRepository implements VehicleRepository {
  final List<Completer<PageResult<Vehicle>>> pending = [];
  final List<VehicleQuery> queries = [];

  @override
  Future<PageResult<Vehicle>> searchVehicles(VehicleQuery query) {
    queries.add(query);
    final completer = Completer<PageResult<Vehicle>>();
    pending.add(completer);
    return completer.future;
  }

  void answer(int index, List<Vehicle> items, {int total = 0}) {
    pending[index].complete(
      PageResult<Vehicle>(
        items: items,
        page: 0,
        size: 20,
        totalElements: total == 0 ? items.length : total,
        totalPages: 1,
      ),
    );
  }

  @override
  Future<Vehicle> getVehicle(String id) => throw UnimplementedError();

  @override
  Future<VehicleStatusSnapshot> getVehicleStatus(String id) =>
      throw UnimplementedError();

  @override
  Future<DriverAssignment?> getCurrentDriver(String id) =>
      throw UnimplementedError();

  @override
  Future<PageResult<DriverAssignment>> getDriverHistory(
    String id, {
    int page = 0,
    int size = 20,
  }) => throw UnimplementedError();
}

void main() {
  test(
    'success: the list holds the vehicles and the status is success',
    () async {
      final repository = ScriptedVehicleRepository();
      final controller = VehicleListController(repository: repository);

      final load = controller.loadVehicles();
      expect(controller.status.value, ViewStatus.loading);
      repository.answer(0, [_vehicle('1'), _vehicle('2')]);
      await load;

      expect(controller.status.value, ViewStatus.success);
      expect(controller.vehicles.map((v) => v.id), ['1', '2']);
      expect(controller.lastLoadedAt.value, isNotNull);
    },
  );

  test(
    'empty: an answer with no vehicles is the empty state, not an error',
    () async {
      final repository = ScriptedVehicleRepository();
      final controller = VehicleListController(repository: repository);

      final load = controller.loadVehicles();
      repository.answer(0, const []);
      await load;

      expect(controller.status.value, ViewStatus.empty);
      expect(controller.failure.value, isNull);
    },
  );

  test(
    'error: a failed search keeps the failure and reports the error state',
    () async {
      final repository = ScriptedVehicleRepository();
      final controller = VehicleListController(repository: repository);

      final load = controller.loadVehicles();
      repository.pending.single.completeError(
        const AppFailure(kind: FailureKind.network, message: 'No connection'),
      );
      await load;

      expect(controller.status.value, ViewStatus.error);
      expect(controller.failure.value?.kind, FailureKind.network);
    },
  );

  test(
    'a slow answer to an old search never overwrites the current one',
    () async {
      final repository = ScriptedVehicleRepository();
      final controller = VehicleListController(repository: repository);

      final first = controller.searchVehicles('DM-1');
      final second = controller.searchVehicles('DM-2');
      repository.answer(1, [_vehicle('2')]);
      await second;
      repository.answer(0, [_vehicle('1')]);
      await first;

      expect(controller.vehicles.map((v) => v.id), ['2']);
      expect(controller.query.value.text, 'DM-2');
    },
  );

  test(
    'search text shorter than two characters is not sent as a filter',
    () async {
      final repository = ScriptedVehicleRepository();
      final controller = VehicleListController(repository: repository);

      final load = controller.searchVehicles('D');
      repository.answer(0, const []);
      await load;

      expect(repository.queries.single.text, isNull);
    },
  );

  test('a first page with more pages to come reports hasMore', () async {
    final repository = ScriptedVehicleRepository();
    final controller = VehicleListController(repository: repository);

    final load = controller.loadVehicles();
    repository.pending.single.complete(
      PageResult<Vehicle>(
        items: [_vehicle('1')],
        page: 0,
        size: 20,
        totalElements: 40,
        totalPages: 2,
      ),
    );
    await load;

    expect(controller.hasMore.value, isTrue);
    expect(controller.totalElements.value, 40);
  });
}
