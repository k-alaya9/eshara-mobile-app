# Handoff: Eshara (إشارة) mobile app

Written 2026-11-12 for the next model working in this repository (second pass the same day: alerts of one vehicle,
«my location», filters sheet S02, sessions for company users, debug edits removed except the role check). Read this first, then `docs/PROGRESS.md` (screen by
screen status), `docs/API_INTEGRATION.md` (which endpoint each feature uses) and `docs/QUESTIONS.md` (open points
Q1–Q40). This folder is **not a git repository**: there is no history to fall back on, so look before you overwrite.

## 1. The project in one paragraph

Eshara is the Flutter app for company users (company admins and fleet managers) of a vehicle tracking and monitoring
platform: live map, vehicle list and details, trips and routes, alerts, incidents and theft mode, vehicle commands,
maintenance, zones, profile, settings (language, light / dark / system, password, sessions). Arabic RTL by default,
English available. Stack: Flutter 3.47.1 / Dart 3.13, GetX (state, DI, routes), Dio, `flutter_secure_storage`,
`hive_ce` (encrypted cache), `flutter_map` + `vector_map_tiles` over offline MBTiles maps from `map-service`, `web_socket_channel` for realtime.

- Run: `flutter run --dart-define-from-file=env/dev.json` (gateway `http://173.208.151.104:8080`, cleartext allowed
  for that host only, monitoring phone).
- Tests: `flutter test` (no network; everything is faked in `test/support`). Live gateway checks in `test/live` are
  skipped unless `LIVE_GATEWAY` and a test account are given.
- Checks: `dart analyze`, `dart format`.

## 2. How the user works

- Reply in **Syrian Arabic** (the user writes Syrian Arabic). Code, comments and docs are in English.
- The user expects the work done end to end: build, test, render, update the docs, then report what is done and what
  is not, honestly. They dislike placeholder or «coming soon» work presented as done.
- Constraints from the first brief, still binding:
  - no mock data in place of the real integration (fakes live in tests only);
  - never embed server credentials, keys, protocol secrets or privileged tokens in the app; no plaintext passwords; no
    logging of tokens, passwords or personal data;
  - do not weaken TLS or add insecure production fallbacks (release builds refuse HTTP);
  - never bypass approvals, never treat a hidden button as authorization, never auto-execute or auto-retry a
    sensitive command (one `Idempotency-Key` per user intent; uncertain → the user resends the same key or discards);
  - do not modify the web repository (`C:\Users\m-Khaled.alaya\Documents\fleet-platform-web`), read it only;
  - tests must not need production credentials or call real APIs;
  - do not remove tests or disable lints to look clean;
  - do not guess endpoint paths: use the backend docs, and record unknowns in `docs/QUESTIONS.md`.
- The user delegated design decisions («ما دخلني انت اعمل الdesign»): make the call, render it, show it.

## 3. Sources of truth

- Backend contract: `C:\Users\m-Khaled.alaya\Documents\fleet-platform-web\back-end-docs\` —
  `INTEGRATION_CONTRACT.md`, `API_STATUS.md`, `PERMISSIONS_MATRIX.md`, `REALTIME_CONTRACT.md`,
  `fleet-platform.openapi.json` (large; read it with PowerShell `ConvertFrom-Json`).
- The web client (how the web calls the same API): `...\fleet-platform-web\src\lib\api\live\*.ts`, its docs in
  `...\fleet-platform-web\docs\`.
- Postman: `C:\Users\m-Khaled.alaya\Documents\postman\Passenger-Reservation-System.postman_collection.json` (a newer
  copy is in the web repo under `handoff\api\postman\`).
- Design handoff (specs per screen M01–M27, S01–S14, state machines, tokens, screenshots):
  `C:\Users\m-Khaled.alaya\Downloads\fleet-handoff-1-core.zip` and `fleet-handoff-2-state-screenshots.zip`. Extract
  single files with `System.IO.Compression.ZipFile` into your scratchpad (specs are in Syrian Arabic). The app's look
  has since been redesigned (section 6); the specs still define the states and the rules.

## 4. Code map

- `lib/core/`: `location/location_service.dart` (the phone's position behind `LocationService`, `geolocator` inside),
  `config/app_config.dart` (dart-defines), `network/` (Dio, `AuthInterceptor` with the contract's 401
  algorithm, `FailureMapper`, `JsonReader`, `ApiEndpoints`), `realtime/` (WebSocket client), `storage/` (tokens,
  preferences), `cache/` (encrypted Hive), `security/permissions.dart`, `theme/` (tokens, theme, `ThemeController`),
  `widgets/` (`app_widgets.dart`, `brand_header.dart`, `code_boxes.dart`), `map/map_view.dart` (the only place
  `flutter_map` is used directly, besides a few layers in pages).
- `lib/features/<feature>/{data,domain,presentation}`: account, alerts, auth, commands, dashboard, fleet, geofences,
  home, incidents, maintenance, more, notifications, shell, start, theft, tracking, trips.
- `lib/app/app_routes.dart`: every route (`/home` is the shell with five tabs; detail pages are pushed routes taking
  an id in `Get.arguments`).
- Conventions:
  - controllers resolve dependencies lazily (`X? _injected; X get _x => _injected ?? Get.find<X>()`) so tests can
    inject fakes; `ViewStatus` for idle / loading / refreshing / success / empty / error;
  - loads that may overlap return the in-flight future; generation counters guard stale answers;
  - first loads that touch shared controllers (the fleet list) start in `onReady`, never during a build;
  - every user-visible string is in `lib/l10n/app_ar.arb` (template) and `app_en.arb`; run `flutter gen-l10n`.
    Edit the ARB files with a small Python script (`json.load` / `json.dump(ensure_ascii=False, indent=2)`), not by
    hand: they are large and Arabic.

## 5. Status (details in `docs/PROGRESS.md`)

Done and tested against the documented contract (not verified on a live server with a real account):
all 10 contract screens and MOB-001…MOB-014 except push. Highlights: two-step sign-in with the e-mailed code
(company admins and super admins), session handling, home dashboard, live map, vehicles, details, zones (M11), trips
and route playback, alerts, incidents, theft mode (S04 / M19 / S05), vehicle commands (M20 / S06), maintenance (M21),
profile (M23), settings (M24), security with password change, sessions and sign out of all devices (M26), about
(M27), dark mode.

Not done / blocked:

- **MOB-007 push notifications**: no device-token API and no sender in the backend (`NOT_IMPLEMENTED`); needs a
  Firebase project and an APNs key from the team. Notification settings (M25) depend on it.
- Profile photo (no backend field, Q35); language and theme are kept on the device (no profile field, Q36).
- Sessions list: the backend gives it to super admins only (Q38). Company users now see **this device as the one
  session** (the backend keeps one session per account) plus «sign out of all devices»; there is still no real list.
- HTTPS: the dev gateway is plain HTTP; release builds refuse HTTP, so an HTTPS address is needed before release.
- Offline maps: the backend must publish Syria as MBTILES (docs/QUESTIONS.md Q43); nothing is published on the VM yet.
- Live verification: theft POSTs, commands, `/auth/reauth`, sessions — need a test account (Q10).
- Android build fails **on this machine** only (JDK 25: «Unable to establish loopback connection»); the user builds
  on their own machine.

## 6. Design system (redesigned 2026-11-11)

- Fonts bundled: IBM Plex Sans Arabic 400–700 and IBM Plex Mono 400–600 (`assets/fonts`, OFL licence registered in
  `main.dart`). Mono text must carry `fontFamilyFallback: AppFonts.monoFallback`, or Arabic letters render as boxes.
- Colours: `AppColors` in `lib/core/theme/app_tokens.dart` is a **palette that switches** (getters reading
  `AppColors.dark`). Consequences:
  - an expression that reads `AppColors.*` **cannot be `const`** (the analyzer reports `INVALID_CONSTANT`);
  - `AppColors.brand` is for headers and bars (white text on it), `AppColors.primary` for buttons, links and
    selected states;
  - `StatusColor.tint` / `.ink` are computed from `.solid` in dark;
  - a label on a background of `AppColors.text` must use `AppColors.surface`, never `Colors.white`.
- `ThemeController` (`lib/core/theme/theme_controller.dart`): light / dark / system, kept in `AppPreferences`; it sets
  the palette, rebuilds the theme and marks every element for rebuild. The offline map is drawn through a colour matrix in dark.
- Tab pages use `BrandHeader` (+ `BrandSearchField`, `BrandTabs`, `BrandHeaderAction`, `StatusChips(onBrand: true)`);
  inner pages get the brand `AppBar` from the theme (rounded lower edge, white title).
- Dates shown inside Arabic text go through `isoDay()` (wrapped in a left-to-right isolate, U+2066…U+2069), or they
  read reversed.

## 7. Verifying the look without a device

No phone or emulator here. To see screens, write a **temporary** widget test (e.g. `test/zz_visual_probe_test.dart`)
that loads the bundled fonts and `materialicons-regular.otf` from `C:\src\flutter\bin\cache\artifacts\material_fonts`
with `FontLoader`, pumps `AppHarness().app(route: ...)`, navigates with `Get.toNamed`, and saves PNGs with
`captureImage` inside `tester.runAsync`. Combine them into contact sheets with Pillow (Python) and look at them.
Set `harness.preferences.themeMode = 'dark'` before `register()` for dark. **Delete the probe test afterwards.**

## 8. Tests

`test/support/app_harness.dart` registers in-memory fakes for every repository (auth, vehicles, tracking, alerts,
trips, incidents, theft, commands, maintenance, geofences, sessions), a memory cache and preferences, connectivity
and the theme controller (light unless a test says otherwise; `AppColors.dark` is reset after each test).
`AppHarness.phoneScreen(tester)` gives a tall phone viewport; scope finders inside the shell's tabs with
`find.descendant` (the shell keeps all tabs built). `FakeLocationService` (`test/support/fake_location.dart`) stands
in for the phone's position. Last full run (2026-11-12, after the second pass): **270 passed, 7 skipped, 3 failed**;
the 3 failures are caused by the role-check debug edit in section 9, not by the code.

## 9. The user's debug edit that is still in the code

Made while chasing the 401 after the e-mailed code. On 2026-11-12 the user asked to remove all of them **except the
first**, which stays on purpose:

- `lib/features/auth/domain/entities/mobile_access.dart`: the role check is **commented out**, so monitoring staff,
  accountants and auditors can enter the app. Consequences: `dart analyze` reports one `unused_local_variable`
  warning (`roles`), and 3 tests fail (`auth_controller_test` ×2, `login_page_test`) because they assert the role
  check. Restore the check (and the warning and the tests go away) when the user says so.

Removed on 2026-11-12: the `print` calls in `api_client.dart` (they printed the per-call headers, `Authorization` and
`X-Reauth-Token` among them), `auth_models.dart` and `auth_repository_impl.dart`, and the hand-built `Authorization`
header of `AuthRemoteDataSource.profile()` together with the `accessToken` parameter of `_loadSession` (the
interceptor sets the header from storage, which is written before the profile is read).

Decided and kept: every request sends `Source: API` (`lib/core/network/dio_factory.dart`, the team's choice
2026-11-12). The 401 after the code went away on 2026-11-11 when the header was removed; if it returns, this header
is the first suspect (`docs/API_INTEGRATION.md`, open point 11).

## 10. Tooling notes for this machine (Windows)

- Use the PowerShell tool; the Bash tool has failed here. Write multi-line Python to a file in your scratchpad and run
  it with `python -I`; long inline scripts break on PowerShell quoting.
- After `dart format` rewrites a file, read it again before using the Edit tool.
- Invisible characters (U+2066 etc.) typed into the Edit tool become literal characters; write `\u2066` escapes with
  a Python script instead.
- Large `const` removals: run `dart analyze --format=machine`, find the `const` that encloses each
  `INVALID_CONSTANT`, remove it, repeat.

## 11. Suggested next steps

1. With the user: restore the role check (section 9) once the sign-in is confirmed, so all tests pass again.
2. Push notifications (MOB-007) as soon as the backend has a device-token endpoint; then M25.
3. Try «my location» and the Android build on a real phone (`geolocator` was added 2026-11-12; the location
   permissions are in `AndroidManifest.xml` and `Info.plist`; nothing was run on a device here).
4. Verify the sensitive flows on the live gateway with a test account (theft, commands, reauth, sessions).
5. Production map provider and the HTTPS gateway address.
