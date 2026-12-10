import '../../../../core/network/json_reader.dart';
import '../entities/alert.dart';

/// Alert occurrences and the alert type catalogue.
///
/// The contract has no endpoint to acknowledge a rule or edit alert types, so those stay read-only here.
abstract interface class AlertRepository {
  Future<PageResult<AlertOccurrence>> listAlerts(AlertQuery query);

  Future<AlertOccurrence> getAlert(String id);

  /// Marks the alert acknowledged. The server records the time.
  Future<AlertOccurrence> acknowledgeAlert(String id);

  /// Links the alert to an existing incident. Throws `conflict` if it is already linked.
  Future<AlertOccurrence> linkAlertToIncident(
    String alertId,
    String incidentId,
  );

  /// Resolves the alert with the operator's note. Throws `conflict` if it cannot be resolved in its current state.
  Future<AlertOccurrence> resolveAlert(String id, {required String resolution});

  Future<PageResult<AlertType>> listAlertTypes({int page = 0, int size = 50});
}
