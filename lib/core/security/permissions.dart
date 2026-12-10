/// Permission codes as the backend names them (`me/permissions`). They are taken from the API's own descriptions in the
/// Postman collection. Verify them against a live `me/permissions` response before relying on one in production.
///
/// A code here only decides what the UI offers. The backend enforces every request, and a 403 is authoritative.
abstract final class Permissions {
  static const vehicleRead = 'VEHICLE_READ';
  static const vehicleLocationRead = 'VEHICLE_LOCATION_READ';
  static const vehicleLocationHistoryRead = 'VEHICLE_LOCATION_HISTORY_READ';
  static const driverRead = 'DRIVER_READ';
  static const tripRead = 'TRIP_READ';
  static const reportRead = 'REPORT_READ';
  static const reportExport = 'REPORT_EXPORT';
  static const maintenanceRead = 'MAINTENANCE_READ';
  static const fuelRead = 'FUEL_READ';
  static const alertRead = 'ALERT_READ';
  static const alertAcknowledge = 'ALERT_ACKNOWLEDGE';
  static const alertUpdate = 'ALERT_UPDATE';
  static const incidentRead = 'INCIDENT_READ';
  static const incidentDetails = 'INCIDENT_DETAILS';
  static const incidentCreate = 'INCIDENT_CREATE';
  static const incidentUpdate = 'INCIDENT_UPDATE';
  static const incidentAssign = 'INCIDENT_ASSIGN';
  static const incidentEscalate = 'INCIDENT_ESCALATE';
  static const incidentNoteCreate = 'INCIDENT_NOTE_CREATE';
  static const incidentClose = 'INCIDENT_CLOSE';
  static const incidentApproveClosure = 'INCIDENT_APPROVE_CLOSURE';
  static const incidentApproveEscalation = 'INCIDENT_APPROVE_ESCALATION';
  static const immobilizationRequest = 'IMMOBILIZATION_REQUEST';
  static const contactDriver = 'CONTACT_DRIVER';
  static const contactFleetManager = 'CONTACT_FLEET_MANAGER';
  static const requestLocation = 'REQUEST_LOCATION';
  static const commandRead = 'COMMAND_READ';
  static const commandCreate = 'COMMAND_CREATE';
  static const commandSensitiveCreate = 'COMMAND_SENSITIVE_CREATE';
  static const commandApprove = 'COMMAND_APPROVE';
  static const geofenceRead = 'GEOFENCE_READ';

  /// The offline maps of `map-service` (every role has it, per the maps guide of 2026-11-17).
  static const mapRead = 'MAP_READ';
  static const geofenceCreate = 'GEOFENCE_CREATE';
  static const geofenceUpdate = 'GEOFENCE_UPDATE';
  static const geofenceDelete = 'GEOFENCE_DELETE';
  static const dashboardRead = 'DASHBOARD_READ';
  static const userRead = 'USER_READ';
}
