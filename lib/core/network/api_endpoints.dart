/// Every request path the app uses, in one place. Paths follow the gateway routing recorded in the web client
/// (`src/lib/api/live/routes.ts`) and in the Postman collection. Path segments are percent-encoded.
abstract final class ApiEndpoints {
  /// Public liveness probe of the gateway. Answers 200 `{"status":"UP"}` without a session.
  static const gatewayHealth = '/actuator/health';

  // ---------------------------------------------------------------- authentication
  static const login = '/auth/login';
  static const refresh = '/auth/refresh';
  static const logout = '/auth/logout';
  static const activate = '/auth/activate';
  static const activationResend = '/auth/activation/resend';
  static const passwordForgot = '/auth/password/forgot';
  static const passwordReset = '/auth/password/reset';
  static const passwordChange = '/auth/password/change';

  /// Checks the signed-in user's password before a sensitive action; answers a one-time token for `X-Reauth-Token`.
  static const reauth = '/auth/reauth';

  /// Authenticator app (TOTP) of the signed-in user (INTEGRATION_CONTRACT §3.9).
  static const mfa = '/auth/mfa';
  static const mfaTotpSetup = '/auth/mfa/totp/setup';
  static const mfaTotpConfirm = '/auth/mfa/totp/confirm';
  static const mfaTotpDisable = '/auth/mfa/totp/disable';
  static const mfaRecoveryCodes = '/auth/mfa/recovery-codes';
  static const myPermissions = '/authentication/api/v1/me/permissions';

  /// Open sessions (`SESSION_READ`, the super admin's in the permission matrix; web `docs/API_STATUS.md` §20).
  static const sessions = '/authentication/api/v1/sessions';

  /// Ends one session (`SESSION_TERMINATE`; the collection's path, web QUESTIONS 2026-11-04 item 3).
  static String session(String userId, String sessionId) =>
      '$sessions/${_seg(userId)}/${_seg(sessionId)}';
  static const profiles = '/authentication/profiles';
  static String userRoles(String userId) =>
      '/authentication/api/v1/users/${_seg(userId)}/roles';

  // ---------------------------------------------------------------- fleet
  static const vehicles = '/fleet-service/api/v1/vehicles';
  static String vehicle(String id) => '$vehicles/${_seg(id)}';
  static String vehicleMaintenancePlans(String id) =>
      '${vehicle(id)}/maintenance-plans';

  /// Theft mode of a vehicle (web D08 / D09): `GET` the state, `POST` to turn it on (with `X-Reauth-Token`).
  static String vehicleTheft(String id) => '${vehicle(id)}/theft';
  static String vehicleTheftCancel(String id) => '${vehicleTheft(id)}/cancel';
  static String vehicleStatus(String id) => '${vehicle(id)}/status';
  static String vehicleDriver(String id) => '${vehicle(id)}/driver';
  static String vehicleDriverHistory(String id) =>
      '${vehicle(id)}/driver/history';

  /// The company's drivers (`DRIVER_READ`); M21 reads `licenseExpiry` from them.
  static const drivers = '/fleet-service/api/v1/drivers';

  // ---------------------------------------------------------------- tracking
  static String trackingVehicle(String id) =>
      '/tracking-service/tracking/vehicle/${_seg(id)}';

  // ---------------------------------------------------------------- trips
  static const trips = '/trip-service/trips';
  static const activeTrips = '/trip-service/trips/active';
  static String trip(String id) => '$trips/${_seg(id)}';
  static String tripTimeline(String id) => '${trip(id)}/timeline';
  static String tripStops(String id) => '${trip(id)}/stops';
  static String tripPlayback(String id) => '${trip(id)}/playback';

  /// Trip report of the report service. Used when `trip-service` is unavailable (see the trip repository).
  static const reportTrips = '/reports/api/v1/reports/trips';
  static const reportMaintenance = '/reports/api/v1/reports/maintenance';

  // ---------------------------------------------------------------- alerts
  static const alertOccurrences = '/alert-engine/api/v1/alert-occurrences';
  static const alertTypes = '/alert-engine/api/v1/alerts';
  static String alertOccurrence(String id) => '$alertOccurrences/${_seg(id)}';
  static String alertAcknowledge(String id) =>
      '${alertOccurrence(id)}/acknowledge';
  static String alertIncidentLink(String id) =>
      '${alertOccurrence(id)}/incident';
  static String alertResolve(String id) => '${alertOccurrence(id)}/resolve';

  // ---------------------------------------------------------------- incidents
  static const incidents = '/incident-provider/api/v1/incidents';
  static const incidentTypes = '/incident-provider/api/v1/incident-types';
  static const incidentActions = '/incident-provider/api/v1/actions';
  static String incident(String id) => '$incidents/${_seg(id)}';
  static String incidentClaim(String id) => '${incident(id)}/claim';
  static String incidentVerify(String id) => '${incident(id)}/verify';
  static String incidentActionsOf(String id) => '${incident(id)}/actions';
  static String incidentActionRequest(
    String id,
    String requestId,
    String decision,
  ) => '${incident(id)}/action-requests/${_seg(requestId)}/$decision';
  static String incidentEscalate(String id) => '${incident(id)}/escalate';
  static String incidentAssign(String id) => '${incident(id)}/assign';
  static String incidentResolve(String id) => '${incident(id)}/resolve';
  static String incidentReview(String id) => '${incident(id)}/review';
  static String incidentClose(String id) => '${incident(id)}/close';
  static String incidentReopen(String id) => '${incident(id)}/reopen';
  static String incidentFalsePositive(String id) =>
      '${incident(id)}/false-positive';
  static String incidentNotes(String id) => '${incident(id)}/notes';
  static String incidentShareLocation(String id) =>
      '${incident(id)}/share-location';
  static String incidentTypeActions(String typeId) =>
      '$incidentTypes/${_seg(typeId)}/actions';

  // ---------------------------------------------------------------- geofences
  static const geofences = '/geofences-service/api/v1/geofences';
  static const geofenceEvents = '/geofences-service/api/v1/geofence-events';
  static String geofence(String id) => '$geofences/${_seg(id)}';
  static String geofenceRules(String id) => '${geofence(id)}/rules';
  static String geofenceAssignments(String id) => '${geofence(id)}/assignments';

  // ---------------------------------------------------------------- dashboard
  static const dashboard = '/dashboard/api/v1/dashboard';
  static const dashboardSummary = '$dashboard/summary';
  static const dashboardAlerts = '$dashboard/alerts';
  static const dashboardOffline = '$dashboard/offline';
  static const dashboardMaintenance = '$dashboard/maintenance';
  static const dashboardMaintenanceSummary = '$dashboard/maintenance/summary';

  // ---------------------------------------------------------------- companies (cmp)
  /// `CompanyResponse` (`name`, `status`, …). Needs `COMPANY_READ`.
  static String company(String id) => '/cmp/api/v1/companies/${_seg(id)}';
  static const dashboardDocuments = '$dashboard/documents';

  // ---------------------------------------------------------------- commands
  static const commandTypes = '/command-service/api/v1/command-types';
  static const commandTemplates = '/command-service/api/v1/command-templates';
  static const commandPolicies = '/command-service/api/v1/command-policies';
  static const commands = '/command-service/api/v1/commands';
  static String vehicleCommands(String vehicleId) =>
      '/command-service/api/v1/vehicles/${_seg(vehicleId)}/commands';
  static String command(String id) => '$commands/${_seg(id)}';
  static String commandAudit(String id) => '${command(id)}/audit';
  static String commandApprove(String id) => '${command(id)}/approve';
  static String commandReject(String id) => '${command(id)}/reject';
  static String commandCancel(String id) => '${command(id)}/cancel';

  // ---------------------------------------------------------------- notifications (push)
  static const notificationDevices = '/notifications/api/v1/devices';
  static String notificationDevice(String token) =>
      '$notificationDevices/${_seg(token)}';
  static const notificationPreferences = '/notifications/api/v1/me/preferences';
  static const notificationTest = '/notifications/api/v1/me/test-notification';

  /// The caller's own notification centre (the bell): newest first, `unread=true` for the unread ones only.
  static const notificationInbox = '/notifications/api/v1/me/notifications';
  static const notificationUnreadCount = '$notificationInbox/unread-count';
  static const notificationReadAll = '$notificationInbox/read-all';
  static String notificationRead(String id) =>
      '$notificationInbox/${_seg(id)}/read';

  // ---------------------------------------------------------------- offline maps (map-service, `MAP_READ`)
  /// Countries with a published map (`[]` when none).
  static const mapCountries = '/map-service/api/v1/maps/countries';

  /// The published map of one country, with its pinned `downloadUrl` and the shared style pack.
  static String mapManifest(String country) =>
      '/map-service/api/v1/maps/${_seg(country.toUpperCase())}/manifest';

  static String _seg(String id) => Uri.encodeComponent(id);
}
