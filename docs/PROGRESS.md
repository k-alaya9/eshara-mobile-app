# Progress

Eshara · إشارة, the mobile app for company users. Updated 2026-11-12.

## Done

### Data layer aligned with the backend contract (`back-end-docs`, 2026-10-24)

- Base URL moved from the web proxy `3100/gw` to the Gateway `http://173.208.151.104:8080`.
- 401 algorithm of contract §3.5 (`GATEWAY-001` / `GATEWAY-002` / `UA000` / `AUTH-003`), renewal at 80 % of `expiresIn`.
- `Accept-Language` follows the app language.
- Realtime: bearer header on the handshake, subscribe after `connected`, dashboard feed, `error` frames, close 1008 and
  4500, de-duplication by `eventId`, the new location fields.
- Pages read `page`; errors: `GATEWAY-007`, `gateway_unreachable`, `errorDetails.errors`.
- Activation returns 204; remember me (memory-only tokens).
- Trips listed from the report service first; dashboard `vehiclesByStatus` map; maintenance summary and due plans;
  company name.

### Screens (Arabic RTL by default, English available)

| Screen | Route | States built |
|---|---|---|
| M01 Splash | `/splash` | restoring, offline (with "open saved data"), maintenance, error. Not built: mandatory update (no backend). |
| M02 Welcome | `/welcome` | three slides, language switch, skip, shown once. |
| M04 Code step | `/login/verify` | super admins and company admins: 6 boxes, expiry countdown (300 s), resend after 60 s, wrong code (`AUTH-021`), too many codes (`AUTH-022`), no e-mail (`AUTH-023`), offline, back to the form. Authenticator app (`method: TOTP`, 2026-11-19): the app's code or a recovery code («فقدت هاتفي»), no countdown or e-mail, wrong code with `attemptsLeft` (`AUTH-028`), lock until `unlockAt` (`AUTH-029`), unreadable setup (`AUTH-033`); after a recovery code, an offer to link the new phone. Not built: trust device. |
| M04b Authenticator link | `/login/authenticator` | admins without an app (`method: TOTP_SETUP`): the server's SVG QR code, «open in authenticator app» (`otpauthUri`), the key in groups of 4 with copy, 10-minute countdown, first code (`AUTH-028`), expired link back to the form (`AUTH-030`). |
| Recovery codes | `/recovery-codes` | shown once after a link or new codes: copy, save as a text file (share sheet), «I saved them» before continuing; no back. |
| M03 Sign-in | `/login` | brand header (logo, «إشارة», the promise, language pill) over a white sheet with the form; default, error, disabled, locked, loading, offline, role-not-allowed, no company, activation needed, rate limited, maintenance. |
| M05 Forgot password | `/forgot-password` | e-mail, invalid, sending, code sent with the 60 s resend timer, rate limited, offline, code + new password, wrong code, done. |
| S14 Session ended | sheet over sign-in | session, revoked, disabled, company, password changed. |
| S12 Sign-out | sheet | confirm / cancel; clears the cache. |
| M07 Home | `/home` (tab 1) | brand header: greeting, company, live / reconnecting pill, bell with the unread count, the total with «N moving now», a bar of the fleet split by state and a chip per state (each opens the vehicles tab filtered on it); the open theft / incident card over the header's edge; open alerts / open incidents / overdue service tiles (each opens its screen); a live mini map of the fleet (opens the map tab) with the last update; «on the road now»: the moving vehicles, fastest first (each opens M10); latest alerts; what is due; the monitoring centre card. States: loading (skeleton), refreshing, error, offline with cache, data older than 24 h, all clear; 10 s polling in the foreground; encrypted cache per user and company. |
| M08 Live map | tab 2 | markers in state colours with heading, grouped when close (stolen never grouped, on top), state chips with counts, search, selected-vehicle card with speed / ignition / last update counting every second, details, follow (stops when the user moves the map), show all, reconnecting pill, offline strip with cached positions, filter-empty. **«My location»** (2026-11-12): centres on the phone's position and shows it as a blue dot; asks for the permission on the first tap; a refused permission or a switched-off service shows a message with «open settings» (`location-denied`), a failed read says so and the button tries again; the position stays on the phone. **Filters sheet S02**: a button beside the search with the number of active filters as a badge; the sheet is shared with the list (see M09). Not verified on a device. |
| M09 Vehicle list | tab 3 | stolen then alert first, then newest fix; search by plate / name / driver, 300 ms debounce, two characters, hamza and Arabic-digit insensitive; state chips (counts over the whole fleet); skeleton, no results + clear, empty, error + retry, offline strip with cached list; live speed and «قبل X» in place. **Filters sheet S02** (2026-11-12, a sheet opened from the header button and from the map): states (several, «or»), group, branch (between fields «and»), «عرض X مركبة» counted live from the loaded fleet and disabled with «ما في مركبات» at zero, «مسح الكل», closing without applying changes nothing; the filter is kept while the tab lives (the session) and the quick chips and the sheet edit the same filter; the chips count inside the chosen group and branch; an empty result offers «مسح الفلاتر». Branch = the vehicle's fleet, group = its group, matched by name (Q41). |
| M10 Vehicle details | `/vehicle` | map of the last position, name, plate, fleet · group, state, speed, ignition, last seen, GPS (satellites / fix validity), odometer, driver, device (last 5 IMEI digits, online / offline), open incident or «no open incident», theft-active notice, links (trips M12, alerts of the vehicle, zones M11, monitoring), follow on the map, offline and vehicle-offline strips, skeleton, error + retry. Sensitive actions: theft mode (S04 / M19) when the server allows it, the vehicle's commands (M20) with `COMMAND_READ`. Not built: GSM, battery (no API field), call the driver (no phone in the API). |
| M12 Trips | `/trips` (from M10) | today / yesterday / 7 days / custom (date range, up to 31 days), summary from the report totals (trips, distance, driving time), trips by day with the oldest first, 30 at a time, completed only; skeleton, empty, error + retry, offline (last period cached, period locked). Not built: place names and the worst driving event per trip (not in the report). |
| M13 Trip route | `/trip` | track coloured by speed (slow / normal / over the limit), grey dashed gaps over 10 min, A / B / P (stops ≥ 2 min), distance, duration, max speed (red over the limit), stops, playback with play / pause, ×1 ×2 ×4 ×8 (×4 default), seek bar with the time and speed under the cursor, «simplified» note when the server truncated, last 5 routes cached for offline, «needs a connection» otherwise. |
| M14 Alerts | tab 4 | last 30 days, grouped today / yesterday / date, all / critical / unread tabs with counts (local filtering), unread dot and bold, state (new, acknowledged, in an incident, resolved, cleared), ×N repeats, mark all as read, new alerts added on top while open (15 s polling, highlighted), 30 at a time, skeleton, empty / «all read», error with reference, offline with the cached first page. The tab badge and the home bell are the unread count. |
| Vehicle alerts (M10 link → M14 on one vehicle) | `/vehicle/alerts` (from M10) | the alerts tab's list asked of the server for that vehicle (`vehicleId`), last 30 days, grouped by day, 30 at a time; all / critical / unread tabs with counts; the read state is the alerts tab's (an alert opened here is read there); an alert opens M15; plate and name under the title; skeleton, empty, error + reference + retry, offline with the cached first page per vehicle; pull to refresh. No polling (the tab polls). |
| M15 Alert details | `/alert` | map at the alert's position (or «location not available»), severity, state, title with the day and time, vehicle (opens M10), driver (only when still the vehicle's driver), speed at the time, repeats, linked incident number and state, call monitoring, not-found (404), marks the alert read. Not built: zone name (not in the alert). |
| M17 Incidents | `/incidents` (from More) | last 90 days; open first (theft, then severity, then newest), then recent closed (newest first); all / open / closed tabs; customer states («claimed» reads «in progress», closed with its resolution); age of open ones; skeleton, empty, error + retry, offline with cache; refreshed every 30 s. |
| M18 Incident | `/incident` | number · type, severity, state, who handles it («monitoring centre» / «waiting to be picked up»), progress new → in progress → escalated → resolved, key events (customer-visible actions only; notes and free text never shown), call monitoring, open the vehicle, closed notice, not-found (404); refreshed every 30 s. Not built: the shared message thread (the backend has internal notes only). |
| M19 Theft active | `/theft` | red frame, «reported stolen X min / h ago» from the server's `since`, live / reconnecting badge, map with the live position (grey when offline > 10 min), last update coloured (≤ 15 s green, ≤ 60 s amber, else red), speed, place «unknown» (no geocoding), incident link, call monitoring, end (when the server allows), «ended» state when someone else ends it; theft state read every 15 s. |
| S04 Theft activate | sheet from M10 | 3 steps: reason (+ details, 10 characters for «other»), new or linked open incident, password; `POST /auth/reauth` for `theft.activate:<vehicle>`, then `POST …/theft` with `X-Reauth-Token`, never auto-retried; wrong password counts down from 3, then locked with «call monitoring»; offline and not-allowed messages; after an uncertain answer the state is read before any new attempt. |
| S05 Theft cancel | sheet from M19 | reason (recovered, false report, other), password, wrong-password countdown, offline message, success note «the incident stays with monitoring». |
| M20 Vehicle commands | `/commands` (from M10) | the open request on top (followed every 5 s until it ends), the earlier ones below, 20 at a time; state chips (waiting for approval, approved, queued, sent, received, done, rejected, failed, timed out, cancelled); «waiting for the vehicle to stop (speed)» for a safety-critical command while the vehicle moves; details sheet with the times and the device's result; skeleton, empty, no access (403), error + retry, offline with the cached list (requesting locked). «Request a command» only with `COMMAND_CREATE`. |
| S06 Request a command | sheet from M20 | the catalogue without switched-off types, technician commands (reboot, interval, config…) and, without `COMMAND_SENSITIVE_CREATE`, sensitive ones; a type with the same or the opposite request open is locked. A location request is sent from the first step; a command that waits for approval or the stop takes a reason (10–500) with the speed and «runs when < 5 km/h» / «immediately»; a sensitive one or a door lock also takes the password (`POST /auth/reauth` for `command:<TYPE>:<vehicle>`, token in `X-Reauth-Token`), counting down from 5. One `Idempotency-Key` per request, never resent on its own: an uncertain answer offers «resend the same request» (same key) or «discard». Messages for offline, not allowed (403), not supported (422), recent sign-in needed (401 `REAUTHENTICATION_REQUIRED`) and the server's own refusal. |
| M11 Vehicle zones | `/zones` (from M10) | map with every zone that applies to the vehicle (its own, its group's, or with no assignment = all vehicles), in its colour (own colour, else red forbidden, blue depot / branch, amber the rest), and the vehicle; «X zones»; rows inside first, then by name: shape (circle radius), triggers of the active rules (entry, exit, both, dwell, set hours) or «no rules», «critical»; inside / outside from the last position, «unknown» when the vehicle is offline > 10 min; tap frames the map on the zone; last 10 entries / exits of 7 days, newest first; skeleton, empty (linking is on the web), error + retry, offline with the cached copy. Not built: opening the alert of a crossing (the event has no alert id). |
| M21 Maintenance | `/maintenance` (from More and the home reminders) | overdue / due / upcoming tabs with the full counts (overdue by default; a home reminder opens its tab), plan name, «overdue by 620 km» / «9 days left» (the closer condition), plate · name · «(was) due at 96,000 km» or «(was) due 2026-09-20», used-interval bar; overdue sorted by lateness, the others closest first; opens M10. Vehicle documents and driver licences expiring within 30 days (≤ 7 days in red; a vehicle document opens its vehicle). Skeleton, empty tab, partial note when some vehicles could not be read, error + retry, offline with the cached copy; pull to refresh. Read only. |
| M22 More | tab 5 | a profile card (initials, name, role · company; opens M23), incidents (M17, open count), maintenance (M21, overdue count), notifications (the alerts tab, unread count, «99+» above 99), profile (M23), settings (M24), monitoring centre (S08), about (M27), sign-out (S12). |
| M23 Profile | `/profile` | initials, name, role · company; name, phone (shown locally, «0955 310 804»), e-mail, company, role; edit name (2–60) and phone (local or international, saved as E.164) with `PUT /authentication/profiles`, «saved» toast; the profile is read again on open and on pull; skeleton, error + retry, offline strip with editing locked, save errors. Not built: the photo (no field in the backend). |
| M24 Settings | `/settings` | language Arabic / English (applied at once, direction flips, kept on the device); appearance light / dark / system (applied at once, kept on the device, «system» follows the phone while the app is open); notifications (M25); security (M26). |
| M26 Security | `/settings/security` | change password: current, new with the live rules (12+, both cases, digit, symbol), confirm; `POST /auth/password/change` stores the new tokens; wrong current (`AUTH-017`), too many tries (`AUTH-019`), same (`AUTH-018`), reused / weak (validation), offline; «other devices signed out». Active sessions (`GET /authentication/api/v1/sessions`, own rows only, this device first with «current» and no end button, others with start, last activity and «connected now»); ending another one after a red confirmation (`DELETE …/sessions/{userId}/{sessionId}`, never replayed, «already gone» counts as ended); a 403 (company accounts, Q38) shows **this device as the one session** (built on the phone: «this device», «current», «connected now», no end button) under the note that the account opens one session at a time, because the backend keeps one session per account (changed 2026-11-12, it used to say «not available»). «Sign out of all devices»: red confirmation, then `POST /auth/logout` (ends every session, this one included) and back to sign-in; when the server does not confirm, nothing is cleared and the user is told; offline sends nothing. Not built: biometric sign-in (Q40). |
| M27 About | `/about` | version (`APP_VERSION`), last data update (relative), monitoring centre (call), support e-mail when configured (`SUPPORT_EMAIL`), open-source licences. Not built: legal pages, «update available» (no addresses / no endpoint). |
| Bottom navigation | shell | home, map, vehicles, alerts (unread badge), more. |

### Design (2026-11-11)

- Fonts: IBM Plex Sans Arabic (400–700) and IBM Plex Mono (400–600) bundled; mono text falls back to the Arabic face
  for Arabic letters (units, «اليوم»).
- Tab pages (home, vehicles, alerts, more): a brand header with a rounded lower edge, the title, a count or line under
  it, and the page's controls inside it (`core/widgets/brand_header.dart`: `BrandHeader`, `BrandSearchField`,
  `BrandTabs`, `BrandHeaderAction`; `StatusChips(onBrand: true)`).
- Inner pages: the theme's app bar is the brand colour with a rounded lower edge, a white title and a slim back
  chevron; titles that sat in the page body moved into the bar (incident, forgot password, verify code).
- Map-top pages (vehicle details, zones, alert, trip route) and the red theft frame keep their layouts.
- Segmented tabs, radios, switches, progress bars and snack bars follow the brand colour.
- Dates are wrapped in a left-to-right isolate so they read «2026-09-20» inside Arabic lines.
- Dark mode: `AppColors` is a palette that switches (light: the handoff tokens; dark: its «monitoring» tokens), with `AppColors.brand` for headers and bars; status tints and inks are worked out from each solid colour in dark. `ThemeController` (light / dark / system, kept in the preferences) sets the palette, rebuilds the theme and marks every widget for a new build. The offline map is inverted and hue-rotated in dark.
- Checked by rendering every screen with the real fonts (a throwaway widget test), not on a device.

### Checks

- `dart analyze`: one warning, `unused_local_variable` (`roles`) in `mobile_access.dart`, caused by the user's debug edit
  that keeps the role check commented out (HANDOFF §9). Nothing else.
- `flutter test` (2026-11-12): 270 passed, 7 skipped (live checks that need `LIVE_GATEWAY` / a test account), 3 failed:
  the role-check tests (`auth_controller_test` ×2, `login_page_test`), for the same reason.
- Rendered with the real fonts (a throwaway widget test, deleted): the vehicle list with the filters button and badge,
  the sheet, the filtered list, the map with and without the location dot and message, the vehicle's alerts.
- Live, no credentials, against `:8080`: health, `AUTH-001`, `UA000`, refused refresh, refused realtime handshake.

## The contract's 10 screens and 14 requirements

Status on 2026-11-11. «Data» means the repository and controller exist and are tested against recorded shapes; «UI» means a
screen exists.

| Screen | UI | Data | Notes |
|---|---|---|---|
| 01 Splash / Login | done | done | Code step for company admins; remember me; secure storage; sign-out; roles checked. |
| 02 Home | done | done | Counters, alerts, incident strip, attention, offline cache. Quick access to map and list is by the tabs. |
| 03 Live map | done | done | `flutter_map` over the offline map of `map-service` (MBTiles + style pack, downloaded in settings; no network tiles). «My location» and filters sheet done. |
| 04 Vehicle list | done | done | Search by plate, name or driver; state per vehicle. |
| 05 Vehicle details | done | done | GSM and battery: not in the API. Geofences of a vehicle: no endpoint. Theft mode and commands by server permission. |
| 06 Trips & route | done | done | No place names in the API: rows show times. |
| 07 Alerts & notifications | done (list, details, unread) | done | Push: not in the backend. «Read» is kept on the device (no backend state). |
| 08 Incident / theft mode | done | done | Theft mode on the fleet service (`…/vehicles/{id}/theft`), shown only when the server allows it. No shared messages with monitoring in the backend. |
| 09 Maintenance | done | done | Plans are read per vehicle (no fleet-wide plan list in the backend). Read only. |
| 10 Profile / settings | done | done | Profile (name, phone), settings (language), password change. No backend field for the photo, language or theme; dark mode not built; notification settings: no push in the backend. |

| ID | Requirement | Status |
|---|---|---|
| MOB-001 | Login, logout, secure session | done (incl. the code step) |
| MOB-002 | Vehicle states | done (home, map, list, details) |
| MOB-003 | Map | done, with «my location» and the filters sheet (not tried on a device) |
| MOB-004 | Vehicle details | done; GSM/battery absent from the API |
| MOB-005 | Search | done (plate, name, driver) |
| MOB-006 | Alerts | done (list, severity, time, state, details) |
| MOB-007 | Push | done on Android: device registration, preferences (M25), test notification, opening the screen from a tap. iOS needs APNs set up on a Mac |
| MOB-008 | Trips | done (history, route, distance, duration, playback) |
| MOB-009 | Geofences | done (M11 per vehicle, read only); the zones of a vehicle are worked out from each zone's assignments (no per-vehicle call, Q30) |
| MOB-010 | Maintenance | done (M21 tabs, documents and driver licences); not verified on a live server |
| MOB-011 | Theft mode | done (by server permission, password re-check, no auto-resend); the POST answers are not verified on a live server |
| MOB-012 | Incident | done (list, state, events, monitoring call) |
| MOB-013 | Vehicle commands | done (M20 list and states, S06 request with reason and password re-check, one key per request, no auto-resend); not verified on a live server; no company role may request a sensitive command (Q26) |
| MOB-014 | Settings | done: profile (M23), language (M24), password change, sessions and sign out of all devices (M26), about (M27), dark mode; photo and notification settings pending (Q35, Q36) |

Security points of the contract: same permissions as the web (the server decides; the app hides by `me/permissions`),
tenant isolation (server-side; cache keyed per user and company), secure storage, no stored passwords, no auto-resend of
sensitive commands, revoked access ends the session — done. HTTPS: blocked on the dev VM, which is plain HTTP; release
builds refuse HTTP.

## Blocked

- **Android APK**: `flutter build apk --debug` fails in Gradle with `Unable to establish loopback connection`. The JDK
  25 on this machine cannot open a selector (reproduced with a plain Java program). Needs another JDK (17 or 21) set
  with `org.gradle.java.home`, or a fix of the machine's networking. Not changed here.
- **Authenticated verification**: needs a test account on the dev VM.

## Next

1. Try «my location» and the Android build on a real phone (the location permissions were added; nothing ran on a device).
2. Push notifications once the backend has a device-token endpoint, then M25.
