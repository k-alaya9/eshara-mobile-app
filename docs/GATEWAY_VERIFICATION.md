# Gateway verification

Checks of 2026-11-09/10 against the development Gateway `http://173.208.151.104:8080`, which the backend contract
(`fleet-platform-web/back-end-docs/INTEGRATION_CONTRACT.md` §1) names as the only API entry point for Flutter.

## Correction of the previous report

The report of 2026-10-24 used the web proxy `http://173.208.151.104:3100/gw/` and concluded that realtime was
`ws://…:3100/gw/ws/realtime?access_token=…`. The backend contract shows both were wrong for a mobile client:

- `/gw/**` on port 3100 is a Next.js route handler that proxies HTTP for the browser. It does not upgrade WebSockets
  (REALTIME_CONTRACT §1, tested by the backend team).
- Flutter uses the Gateway on 8080, and sends the realtime token in the `Authorization` header, never in the URL.

## Configured values

| Setting | Value | Where |
|---|---|---|
| `API_BASE_URL` | `http://173.208.151.104:8080` | `env/dev.json` |
| `API_CLEARTEXT_HOSTS` | `173.208.151.104` | `env/dev.json` (HTTP for this host only, never in release) |
| Realtime | `ws://173.208.151.104:8080/ws/realtime`, header `Authorization: Bearer …` | `AppConfig.realtimeUri()`, `CoreBinding` |
| `MONITORING_PHONE` | `011 224 7700` | `env/dev.json` |

Run with `flutter run --dart-define-from-file=env/dev.json`.

## Probes without credentials

| Request | Response | Meaning |
|---|---|---|
| `GET :8080/actuator/health` | 200 `UP` | Gateway reachable. |
| `GET :8080/auth/login` | 400 | Auth route exists (POST only). |
| `GET :8080/fleet-service/api/v1/vehicles` (no token) | 401 | Protected route. |
| `GET :8080/gw/...` | 404 | `/gw` must never be sent to the Gateway. |

## Flutter code against the live Gateway

```bash
flutter test --dart-define-from-file=env/dev.json --dart-define=LIVE_GATEWAY=true test/live/gateway_live_test.dart
```

| Check | Result (2026-11-10) |
|---|---|
| Configured base is `…:8080` at the root | pass |
| `GET /actuator/health` through Dio | pass, 200 |
| Sign-in with a nonexistent account | pass: `unauthorized`, `AUTH-001`, 401 |
| Protected call without a session | pass: `sessionEnded`, `UA000`, 401 |
| Refresh with a bogus refresh token | pass: `denied` |
| Realtime handshake with an invalid bearer token | pass: never `live`, stops `offline` |
| Authenticated reads, realtime `connected`, `subscribe` | **skipped: no test account** |

The default `flutter test` skips these and runs the 155 unit and widget tests.

## Not verified

- Any authenticated answer (needs a test account: `LIVE_LOGIN_IDENTIFIER`, `LIVE_PASSWORD`).
- Live positions: the backend notes that gps-adapter is not deployed on the VM, so no position arrives there
  (contract §10.4).
- iOS: ATS blocks plain HTTP; no exception was added (needs a Mac to build and test).
- Android on a device: the APK build is blocked on this machine (see `docs/PROGRESS.md`).
