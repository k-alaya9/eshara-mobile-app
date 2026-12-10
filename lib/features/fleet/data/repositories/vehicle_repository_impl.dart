import '../../../../core/network/json_reader.dart';
import '../../domain/entities/vehicle.dart';
import '../../domain/repositories/vehicle_repository.dart';
import '../datasources/vehicle_remote_data_source.dart';

class VehicleRepositoryImpl implements VehicleRepository {
  VehicleRepositoryImpl({required this.remote, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final VehicleRemoteDataSource remote;
  final DateTime Function() _clock;

  /// The plate is searched first, then the vehicle's name (`vehicleModel`), then the VIN. The gateway filters each
  /// field on its own, so the search box tries them in turn until one finds something.
  @override
  Future<PageResult<Vehicle>> searchVehicles(VehicleQuery query) async {
    final text = query.text?.trim();
    final hasText = text != null && text.isNotEmpty;
    var page = await remote.search(query, plateNumber: hasText ? text : null);
    if (hasText && page.totalElements == 0) {
      page = await remote.search(query, vehicleModel: text);
    }
    if (hasText && page.totalElements == 0) {
      page = await remote.search(query, vin: text);
    }
    final now = _clock().toUtc();
    return PageResult<Vehicle>(
      items: [for (final dto in page.items) dto.toEntity(receivedAt: now)],
      page: page.page,
      size: page.size,
      totalElements: page.totalElements,
      totalPages: page.totalPages,
    );
  }

  @override
  Future<Vehicle> getVehicle(String id) async {
    final dto = await remote.get(id);
    return dto.toEntity(receivedAt: _clock().toUtc());
  }

  @override
  Future<VehicleStatusSnapshot> getVehicleStatus(String id) async {
    final dto = await remote.status(id);
    return dto.toEntity(id, receivedAt: _clock().toUtc());
  }

  @override
  Future<DriverAssignment?> getCurrentDriver(String id) async {
    final dto = await remote.currentDriver(id);
    return dto?.toEntity();
  }

  @override
  Future<PageResult<DriverAssignment>> getDriverHistory(
    String id, {
    int page = 0,
    int size = 20,
  }) async {
    final result = await remote.driverHistory(id, page: page, size: size);
    return PageResult<DriverAssignment>(
      items: [for (final dto in result.items) dto.toEntity()],
      page: result.page,
      size: result.size,
      totalElements: result.totalElements,
      totalPages: result.totalPages,
    );
  }
}
