import '../../../../core/network/json_reader.dart';
import '../entities/vehicle.dart';

/// Vehicles the signed-in user may see. The backend scopes every result to the user's tenant: a vehicle id alone
/// grants no access.
abstract interface class VehicleRepository {
  Future<PageResult<Vehicle>> searchVehicles(VehicleQuery query);

  /// Throws `notFound` for a vehicle outside the user's scope.
  Future<Vehicle> getVehicle(String id);

  Future<VehicleStatusSnapshot> getVehicleStatus(String id);

  /// The driver now assigned, or null when none is.
  Future<DriverAssignment?> getCurrentDriver(String id);

  Future<PageResult<DriverAssignment>> getDriverHistory(
    String id, {
    int page = 0,
    int size = 20,
  });
}
