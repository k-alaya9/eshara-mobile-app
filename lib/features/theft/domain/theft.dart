import '../../auth/domain/entities/reauth.dart';

export '../../auth/domain/entities/reauth.dart';

/// Why the user reports a theft (S04, the web's D08 values).
enum TheftReason {
  notInPlace('not_in_place'),
  driverReported('driver_reported'),
  suspiciousMovement('suspicious_movement'),
  other('other');

  const TheftReason(this.wire);

  final String wire;
}

/// Why theft mode ends (S05, the web's D09 values).
enum TheftEndReason {
  recovered('recovered'),
  falseReport('false_report'),
  other('other');

  const TheftEndReason(this.wire);

  final String wire;
}

/// An open incident on the vehicle that a theft report may be linked to.
class TheftIncidentRef {
  const TheftIncidentRef({
    required this.id,
    this.number,
    this.title,
    this.type,
  });

  final String id;
  final String? number;
  final String? title;
  final String? type;
}

/// Theft mode while it is on.
class TheftActive {
  const TheftActive({
    this.since,
    this.incidentId,
    this.incidentNumber,
    this.activatedById,
    this.activatedByName,
  });

  /// When it was turned on, by the server's clock (M19 rule 5).
  final DateTime? since;
  final String? incidentId;
  final String? incidentNumber;
  final String? activatedById;
  final String? activatedByName;
}

/// `GET /fleet-service/api/v1/vehicles/{id}/theft`. Missing fields take the safe value: nothing allowed.
class TheftState {
  const TheftState({
    required this.vehicleId,
    this.active,
    this.canActivate = false,
    this.canCancel = false,
    this.openIncidents = const [],
    this.vehicleOnline,
  });

  final String vehicleId;
  final TheftActive? active;

  /// The server says this user may turn it on / off for this vehicle.
  final bool canActivate;
  final bool canCancel;

  /// Open incidents of the vehicle, for «link to an open incident».
  final List<TheftIncidentRef> openIncidents;
  final bool? vehicleOnline;

  bool get isActive => active != null;
}

class TheftActivation {
  const TheftActivation({this.incidentId, this.incidentNumber, this.since});

  final String? incidentId;
  final String? incidentNumber;
  final DateTime? since;
}

/// Theft mode of a vehicle. The server checks the permission (`VEHICLE_THEFT_ACTIVATE`, `VEHICLE_THEFT_CANCEL`) and
/// the password on every call; the app only follows what [TheftState] allows.
abstract interface class TheftRepository implements Reauthenticator {
  Future<TheftState> state(String vehicleId);

  /// Turns theft mode on. [reauth] is the token of a password check made for this vehicle. Never retried on its own:
  /// after an uncertain answer, read [state] before sending again (S04 rule 2).
  Future<TheftActivation> activate(
    String vehicleId, {
    required TheftReason reason,
    String? details,
    String? linkIncidentId,
    required ReauthToken reauth,
  });

  /// Turns it off with the password again. The incident stays open at the monitoring centre (S05).
  Future<void> cancel(
    String vehicleId, {
    required TheftEndReason reason,
    String note = '',
    required String password,
  });

  /// Checks the password for [operation] (for example `theft.activate:173`). A wrong password is `unauthorized`.
  @override
  Future<ReauthToken> reauthenticate({
    required String password,
    required String operation,
  });
}
