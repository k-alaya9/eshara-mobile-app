# API and integration mapping

Status of the data, business and first UI layers of the Flutter client. It maps each feature to its controller,
repository, endpoints and the web reference, and records what the contract does not establish.

**Evidence used (newest first)**

- The backend contract in the web repository, `fleet-platform-web/back-end-docs/` (written 2026-10-24 from the backend
  source): `INTEGRATION_CONTRACT.md`, `REALTIME_CONTRACT.md`, `PERMISSIONS_MATRIX.md`, `API_STATUS.md`,
  `fleet-platform.openapi.json`. **This is the reference.** Where it disagrees with older evidence, it wins.
- The web client (`fleet-platform-web/src/lib/api/live/*.ts`), especially `dashboard.ts` and `maintenance-plans.ts`.
- The mobile design handoff (`fleet-handoff-1-core.zip`, `fleet-handoff-2-state-screenshots.zip`): specs `M01`–`M07`,
  `M22`, `S12`, `S14`, the tokens and the state screenshots.
- `Passenger-Reservation-System.postman_collection.json` (no saved responses).

Labels: **contract** (stated in `back-end-docs`), **live** (checked against the dev Gateway from this project, see
`GATEWAY_VERIFICATION.md`), **web** (read by the web client), **postman** (request bodies only), **unverified**.

## Foundation

| Concern | Where | Notes |
|---|---|---|
| Base URL | `env/dev.json` → `core/config/app_config.dart` | `API_BASE_URL=http://173.208.151.104:8080`, the Gateway (contract §1, live). `3100/gw` is the web's Next.js proxy for browsers; Flutter does not use it. Trailing slash removed. HTTP only for hosts in `API_CLEARTEXT_HOSTS`, never in release. |
| Realtime URL | `AppConfig.realtimeUri()` | `ws://173.208.151.104:8080/ws/realtime` (`<base>/ws/realtime`; `wss` for HTTPS). The token goes in the handshake's `Authorization` header (contract, REALTIME §1), never in the URL. `REALTIME_URL` overrides the URL. |
| Monitoring number | `MONITORING_PHONE` in `env/dev.json` | `011 224 7700` from the M03 spec. No backend endpoint has it. Empty hides it. |
| HTTP | `core/network/dio_factory.dart` (`ApiNetwork`) | One `Dio`, one `TokenRefresher` shared with realtime. `Accept-Language: ar|en` follows the app language. `source: API` header (added in the project; the contract says clients need not send `Source`). |
| 401 handling | `core/network/interceptors/auth_interceptor.dart` | Contract §3.5: `GATEWAY-002` / `UA000` / other 401 → one shared refresh, one retry; `GATEWAY-001` → session ends without a refresh; refresh refused (`AUTH-003`) → session ends. The token is renewed before a request once 80 % of `expiresIn` has passed. `noAutoRetry` requests are never replayed. |
| Tokens | `core/storage/token_storage.dart` | Keystore/Keychain. "Remember me" off keeps them in memory only. `renewAfter` stored with them. Never logged. |
| Errors | `core/errors/failure_mapper.dart` | Both envelopes. `503 GATEWAY-007` → maintenance; proxy `502 gateway_unreachable` → network; `U403` (disabled) and `U423` (locked) keep their codes; `errorDetails.errors[0]` is the message when there is no `Message`. |
| Pages | `core/network/json_reader.dart` | `{content, page, size, totalElements, totalPages}` (contract §6); `number` still read as a fallback. |
| Session end | `core/session/session_events.dart` | `UA000`, `GATEWAY-001`, `AUTH-003` end the session; the S14 sheet shows the reason. |
| Offline cache | `core/cache/cache_store.dart` | Hive box encrypted with AES-256, key in the keystore. Keyed per user and company. Cleared on sign-out and session end. |
| Preferences | `core/storage/app_preferences.dart` | Language, welcome seen, last home key. Nothing sensitive. |
| Connectivity | `core/connectivity/connectivity_service.dart` | `connectivity_plus`; a failed request is still the final word on "offline". |

## Mobile access

`features/auth/domain/entities/mobile_access.dart`: the app is for `COMPANY_ADMIN` and `FLEET_MANAGER` (M03 rule 3,
PERMISSIONS_MATRIX §1). Any other role, `userType: UNASSIGNED`, or an account still waiting for activation is signed
out again and shown the matching M03 state. The server still decides every request.

**Currently the role check is commented out** (the user's debug edit, kept on purpose, HANDOFF §9): every role gets in
and only `noCompany` / `activationRequired` are refused. The 3 tests that assert the role check fail until it is back.

## Feature map

| Feature | Controller(s) | Repository → source | Endpoints | Basis |
|---|---|---|---|---|
| Authentication | `AuthController`, `LoginController`, `ForgotPasswordController`, `AccountController`, `ProfileController` (M23: `PUT /authentication/profiles` flat `{firstName, lastName, phone}`; the e-mail from `info.email`, else `me/permissions` `loginValue`), `ChangePasswordController` (M26), `SessionsController` (M26: `GET /authentication/api/v1/sessions` own rows, `DELETE …/sessions/{userId}/{sessionId}` with `noAutoRetry`, 403 = not available; «sign out of all devices» = `POST /auth/logout`, local sign-out only after the server confirms) | `AuthRepository` → `AuthRemoteDataSource` | `POST /auth/login` → `{accessToken, refreshToken, expiresIn}`, or for super admins and company admins first `{verificationRequired: true, expiresIn: 300}` with a code e-mailed, then the same call with `verificationCode` (400 `AUTH-021` wrong/used/expired, 429 `AUTH-022` 10 codes an hour, 403 `AUTH-023` no e-mail; the same call without a code sends a new one — web `src/lib/api/live/auth.ts`, web `docs/API_STATUS.md` VERIFIED); since 2026-11-18 the answer also carries `method` (`EMAIL`, `TOTP_SETUP` with `totpSetup {secret, otpauthUri, qrCode, expiresIn: 600}`, `TOTP`), the same call takes `recoveryCode` instead of `verificationCode`, and the tokens answer may carry `recoveryCodes` (400 `AUTH-028` with `errorDetails.attemptsLeft`, 429 `AUTH-029` with `unlockAt`, 400 `AUTH-030`, 500 `AUTH-033`); security settings: `GET /auth/mfa`, `POST /auth/mfa/totp/setup|confirm|disable`, `POST /auth/mfa/recovery-codes` (`MfaRepository`, `MfaController`; 422 `AUTH-024`, 423 `AUTH-025`, 409 `AUTH-031`, 403 `AUTH-032`) — contract §3.9; every sign-in call also sends `device {platform, manufacturer, model, osName, osVersion, appVersion}` from `device_info_plus` / `package_info_plus` (`PlatformSessionDevice`; unknown fields left out; the sign-in never waits more than 2 s for it), and the sessions list reads `device` (null = «جهاز غير معروف») — session device guide 2026-11-19, backend not built yet; `POST /auth/refresh` (refresh token not rotated); `POST /auth/logout` (ends every session of the account); `POST /auth/activate` → **204**; `POST /auth/activation/resend` (needs the token); `POST /auth/password/forgot` → 202 and a 6-digit e-mailed code; `POST /auth/password/reset {loginValue, resetCode, newPassword}` → 204; `POST /auth/password/change` → new tokens; `GET/POST/PUT /authentication/profiles`; `GET /authentication/api/v1/me/permissions` | contract §3, live (failure paths) |
| Home | `HomeController` | `HomeRepository` (composes the repositories below) | dashboard `summary` (`vehiclesByStatus` map), `alert-occurrences?status=OPEN`, `incidents`, `maintenance/summary` + each vehicle's `maintenance-plans`, dashboard `documents`, `GET /cmp/api/v1/companies/{id}` (`COMPANY_READ`; left out if refused), vehicle lookups for plates | contract §8, web |
| Vehicles, map | `FleetController` (map and list), `VehicleListController`, `VehicleDetailsController` | `VehicleRepository`, `TrackingRepository`, `IncidentRepository` | `GET /fleet-service/api/v1/vehicles` (pages of 100, up to 1000; `currentDriver`, `fleet`, `group`, `currentDeviceId`, `tracking` read from each row; search tries `plateNumber`, then `vehicleModel`, then `vin`), `…/{id}`, `…/{id}/status`, `…/{id}/driver`; `GET /tracking-service/tracking/vehicle/{id}` (`satellites`, `valid`, `ignition`, `odometerMeters`); `GET /incident-provider/api/v1/incidents?vehicleId=`; live positions over `/ws/realtime` | contract §8.2, §8.5, OpenAPI |
| Live tracking | `LiveTrackingController` | `TrackingRepository` + `RealtimeClient` | `GET /tracking-service/tracking/vehicle/{id}`; WebSocket `/ws/realtime` | contract §8.2, REALTIME |
| Trips | `VehicleTripsController` (M12), `TripRouteController` (M13), `TripListController`, `TripDetailsController` | `TripRepository` | **List: `GET /reports/api/v1/reports/trips?vehicleId=&from=&to=&status=COMPLETED`** with its `totals` (`distanceKm`, `drivingHours`); falls back to `GET /trip-service/trips` on 403 (no `REPORT_READ`) or 503. Playback `GET /trip-service/trips/{id}/playback?limit=3000` → `points` and `timeline` (`STOP_STARTED`, `SPEED_LIMIT_EXCEEDED`, `HARSH_*`, with `speedLimitKmh`) and `truncated`. `/stops` is a bare array (OpenAPI); older object shapes are still read. | contract §8.2, OpenAPI |
| Alerts | `AlertsFeedController` (M14), `VehicleAlertsController` (alerts of one vehicle: the same list call with `vehicleId`, read state shared with the feed), `AlertDetailsController` (M15), `AlertListController` | `AlertRepository`, `IncidentRepository` (linked incident) | `GET /alert-engine/api/v1/alert-occurrences`, `…/{id}`, `POST …/{id}/acknowledge`, `…/resolve`, `…/incident`; types `GET /alert-engine/api/v1/alerts` | contract §8.1 (`CLEARED` kept as its own status) |
| Incidents (customer) | `IncidentsFeedController` (M17), `CustomerIncidentController` (M18); monitoring-side `IncidentQueueController`, `IncidentDetailsController` | `IncidentRepository` | `GET /incident-provider/api/v1/incidents?from=` (90 days), `GET …/{id}` (timeline filtered to customer actions) | contract §8.4 |
| Theft mode | `TheftActiveController` (M19), `TheftActivateController` (S04), `TheftCancelController` (S05) | `TheftRepository` | `GET /fleet-service/api/v1/vehicles/{id}/theft` (verified by the web with the mode off), `POST …/theft` with `X-Reauth-Token` (`noAutoRetry`), `POST …/theft/cancel`, `POST /auth/reauth {password, operation}` sent with the current token outside the 401 handling | web `src/lib/api/live/theft.ts`, web docs/QUESTIONS.md (2026-11-04) |
| Geofences | `VehicleZonesController` (M11), `GeofenceListController`, `GeofenceDetailsController` | `GeofenceRepository`, `VehicleRepository` (group and company of the vehicle) | `/geofences-service/api/v1/geofences`, rules, assignments, events | contract §8.6 |
| Maintenance | `MaintenanceBoardController` (M21: plans per vehicle of the fleet list, `dashboard/documents?withinDays=30`, `GET /fleet-service/api/v1/drivers` → `licenseExpiry`), `MaintenanceController` (log) | `MaintenanceRepository`, `DashboardRepository` | `dashboard/maintenance`, `dashboard/maintenance/summary` (`plans.overdue/dueSoon`), `GET /fleet-service/api/v1/vehicles/{id}/maintenance-plans` (`due.status OK/DUE_SOON/OVERDUE`), `GET /reports/api/v1/reports/maintenance` | contract §8.7, web |
| Dashboard | `DashboardController` | `DashboardRepository` | `summary?period=today|7d|30d`, `/alerts`, `/offline`, `/documents`; same summary pushed by realtime `dashboard.summary` | contract §8.8 |
| Commands | `VehicleCommandsController` (M20), `CommandRequestController` (S06) over `VehicleCommandController` | `CommandRepository`, `Reauthenticator` | `/command-service/api/v1/…` with `Idempotency-Key` | contract §8.3 |
| Notifications | `NotificationController` | `AlertRepository` | open alerts (no feed, no push in the backend) | contract §8.9 |

## Realtime protocol (REALTIME_CONTRACT)

- Connect `ws://<gateway>/ws/realtime` with `Authorization: Bearer <accessToken>` on the handshake (`dart:io`).
- Wait for `connected`, then send `{"type":"subscribe"}` and, when wanted, `{"type":"subscribe-dashboard","period":…}`.
  Both are sent again after every reconnect; the server keeps no subscription.
- Frames handled: `connected`, `subscribed` (a snapshot of the last 24 h follows), `vehicle.location.updated`
  (`eventId`, `vehicleId`, `fleetId`, `driverId`, `latitude`, `longitude`, `speed`, `heading`, `status`, `ignition`,
  `timestamp`), `dashboard.summary`, `error` (connection stays open), `pong`. Unknown types are ignored.
- Positions are de-duplicated by `eventId`; an older fix than the newest seen for a vehicle is dropped.
- `ping` every 25 s; 60 s of silence → reconnect. Close **1008** → refresh, then reconnect; **4500**, 1011, 1006 →
  reconnect with back-off (1 s doubling to 30 s, +20 % jitter). A refused handshake also refreshes first. A denied
  refresh stops the client (`offline`). Five failures in a row stop it too.
- Stale: 10 minutes (`AppConfig.realtimeStaleAfter`, as the web).
- Alerts, incidents and commands are **not** pushed: the home screen polls them every 10 s while open.

## Sensitive operations

- Commands, incident actions, approvals and reviews are sent with `noAutoRetry`; a 401 after a renewal is returned as
  `TOKEN_RENEWED`, not as a session end.
- A timeout after the request left the app is `uncertain`; the app never repeats it on its own. One `Idempotency-Key`
  per command submission; a deliberate resend reuses it.
- A sensitive command (and a door lock) is preceded by `POST /auth/reauth {password, operation: command:<TYPE>:<vehicleId>}`;
  the one-time token goes as `X-Reauth-Token` on `POST …/vehicles/{id}/commands` and is never logged or stored. The
  password field is cleared after the check. `reason` is sent only when given (it is optional in the contract).
- M20 reads `GET …/vehicles/{id}/commands` (20 per page) and the open request with `GET …/commands/{id}` every 5 s.

## Discrepancies and open points

| # | Topic | Sources | What the app does | Needed to close |
|---|---|---|---|---|
| 1 | Transport | Gateway is plain HTTP on the dev VM. | HTTP only for listed hosts, never in release. | HTTPS before a release. |
| 2 | Reset by code, not link | M05 design says "link valid one hour"; the backend e-mails a 6-digit code valid 15 min. | Two steps: e-mail, then code + new password. | Product to confirm the copy. |
| 3 | Remember me | M03: 30-day refresh token. Backend: 7-day refresh token, no device sessions. | Off → tokens in memory only. On → keystore. | — |
| 4 | One session per account | Contract §10.1: signing in on the phone signs out the web, and logout ends both. | The S12 sheet says so. | Product decision. |
| 5 | Mobile roles | Custom company roles (e.g. `DISPATCHER`) exist; M03 allows only company admin and fleet manager. | Only `COMPANY_ADMIN` / `FLEET_MANAGER`. | Confirm custom roles stay out. |
| 6 | M04 extras (trust device, backup code, SMS), tenant picker (M06), mandatory update (M01) | The backend's second step is the e-mailed code only; a tenant user has one `companyId`. | The e-mailed code step is built (`/login/verify`); the rest is not. | Backend support. |
| 7 | Push, notification feed | `NOT_IMPLEMENTED`. | In-app counts from open alerts. | Product decision. |
| 8 | Company switch | M07 header chevron opens a picker. | No chevron (one company per user). | — |
| 9 | Stolen count | M07 shows six cards that add up to "all"; the dashboard also counts `STOLEN`. | Stolen counted under "alarm". | Confirm. |
| 10 | Fonts | IBM Plex Sans Arabic / Mono, named in the tokens. | Bundled since 2026-11-11 (`assets/fonts`, OFL). | — |
| 11 | `Source` header | Contract: `Source: WEB` is required by Authentication and added by the Gateway when missing; the web sends none and the Postman collection sends `WEB` on all 27 Authentication calls. | **Sends `Source: API` on every request** (the team's decision, 2026-11-12; `dio_factory.dart`). On 2026-11-11 the team saw 401 on `GET /authentication/profiles` right after the e-mailed code with this header and none without it; if the 401 comes back, this header is the first suspect. | If mobile sessions must be told apart, the backend has to accept a mobile `Source` value for signed-in calls; until then the app sends what the web sends. |
| 12 | Tracking REST | The web recorded no route on 18/10. | 404 → no position yet. | Recheck with a session. |

## Not implemented

The profile photo, notification settings (M25), biometric sign-in (M26). Vehicle and
driver editing, device service, costs, documents upload, geofence editing, rule editing, response plans, billing, RBAC
administration, sign-up and activation screens (the web has them), MFA.
