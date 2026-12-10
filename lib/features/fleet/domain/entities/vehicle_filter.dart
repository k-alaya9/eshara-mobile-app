import 'package:flutter/foundation.dart';

import 'fleet_vehicle.dart';

/// The filters of the map and the vehicle list (S02): states, group and branch.
///
/// Between the fields the rule is «and», inside the states it is «or»; no states chosen means all of them (S02 rule 1).
/// A vehicle's «branch» is its fleet (`fleet` in the vehicle record) and its «group» is its vehicle group; both are
/// matched by name, which is all the vehicle record carries (docs/QUESTIONS.md Q41).
@immutable
class VehicleFilter {
  const VehicleFilter({this.statuses = const {}, this.group, this.branch});

  static const none = VehicleFilter();

  final Set<VehicleLiveStatus> statuses;
  final String? group;
  final String? branch;

  bool get isEmpty => statuses.isEmpty && group == null && branch == null;

  /// The number on the filters button: several states count as one filter (S02).
  int get activeCount =>
      (statuses.isEmpty ? 0 : 1) +
      (group == null ? 0 : 1) +
      (branch == null ? 0 : 1);

  /// The one state when exactly one is chosen: the quick chip that shows as selected.
  VehicleLiveStatus? get singleStatus =>
      statuses.length == 1 ? statuses.single : null;

  VehicleFilter withStatuses(Set<VehicleLiveStatus> next) =>
      VehicleFilter(statuses: next, group: group, branch: branch);

  VehicleFilter withGroup(String? name) =>
      VehicleFilter(statuses: statuses, group: name, branch: branch);

  VehicleFilter withBranch(String? name) =>
      VehicleFilter(statuses: statuses, group: group, branch: name);

  /// Whether [vehicle] passes every field, its state worked out at [now].
  bool matches(FleetVehicle vehicle, DateTime now) =>
      matchesScope(vehicle) &&
      (statuses.isEmpty || statuses.contains(vehicle.statusAt(now)));

  /// Group and branch only: the scope the quick state chips count inside.
  bool matchesScope(FleetVehicle vehicle) =>
      (group == null || vehicle.groupName == group) &&
      (branch == null || vehicle.fleetName == branch);

  @override
  bool operator ==(Object other) =>
      other is VehicleFilter &&
      other.group == group &&
      other.branch == branch &&
      setEquals(other.statuses, statuses);

  @override
  int get hashCode =>
      Object.hash(group, branch, Object.hashAllUnordered(statuses));
}
