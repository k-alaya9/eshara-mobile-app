# Eshara · إشارة

The mobile app of Eshara for company users (company admins and fleet managers): live vehicle positions, alerts,
trips, incidents and theft mode, vehicle commands, maintenance, zones, profile and settings. Arabic (right to left)
by default, English available. Built with Flutter, GetX and Dio against the platform's gateway.

The Android application ID and the iOS bundle ID are `com.pro.eshara`. The Dart package keeps its first name,
`fleet_platform_mobile`, which people never see.

## Run

```bash
flutter run --dart-define-from-file=env/dev.json
```

## Docs

- [docs/PROGRESS.md](docs/PROGRESS.md): screens, states and the status of every requirement.
- [docs/API_INTEGRATION.md](docs/API_INTEGRATION.md): which endpoint each feature uses.
- [docs/QUESTIONS.md](docs/QUESTIONS.md): open questions for the product and the backend.
- [docs/GATEWAY_VERIFICATION.md](docs/GATEWAY_VERIFICATION.md): what was checked against the live gateway.
