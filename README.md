# Bhakti (working name)

Daily Jyotish + Panchang companion app (Flutter). See [docs/PLAN.md](docs/PLAN.md) for the product and architecture plan.

## Getting started

Flutter version is pinned in `.fvmrc` (use [FVM](https://fvm.app)) and `app/pubspec.yaml`.

```bash
cd app
flutter pub get
flutter gen-l10n
flutter run --flavor dev --dart-define-from-file=config/dev.json
```

Flavors: `dev`, `staging`, `prod` (Android product flavors; config in `app/config/<flavor>.json`, non-secret values only).
Locales: `mr` (default), `en` — strings in `app/lib/l10n/*.arb`.

Checks (same as CI): `dart format lib test`, `flutter analyze`, `flutter test`.

## Panchang engine

`backend/panchang` computes Panchang (tithi with end time, nakshatra, yoga, karana, amanta month incl. Adhik, sunrise/sunset, Rahu Kaal, vrats and a few festivals) with no external API or data. Tests check it against known 2025-26 dates. `npm test` inside that folder.

## Dinvishesh

`backend/dinvishesh` serves reviewed "this day" items: curated Marathi entries plus candidates ingested from Marathi Wikipedia that a human approves (CC BY-SA attribution carried through). See [backend/dinvishesh/README.md](backend/dinvishesh/README.md).

## Forecast content (AI draft, human review)

`backend/content` drafts daily rashi forecasts (Claude, grounded in real Panchang and Chandra bala), validates them, and holds them for a human reviewer. Only approved text is served. See [backend/content/README.md](backend/content/README.md).

## Local dev API

The dev server serves real Panchang plus placeholder predictions/Dinvishesh. The app talks to the API described in [docs/api/openapi.yaml](docs/api/openapi.yaml). Until the real backend exists, run the mock (fake content, no dependencies):

```bash
cd backend/mock && npm start   # http://localhost:8787
```

The `dev` flavor points at `http://10.0.2.2:8787` (Android emulator -> host).

## Status

M0: app skeleton, Android flavors, lint, i18n, PR CI.
M1: OpenAPI contract, mock API, app networking + cache-first repository, home screen rendering today's bundle.
Backend on Firebase: shared API logic, Firestore stores, `api` function behind Hosting, nightly draft/ingest jobs, review tool against Firestore; see backend/firebase/README.md. Tested against a fake Firestore only.
M12: background top-up: a periodic job (WorkManager on Android, BGTaskScheduler on iOS, about every 12 h, network required) downloads the next 14 days and re-plans the morning notifications even if the app is not opened; Settings shows the last run. Not verified on a device.
M11: richer content: weekly outlook card (drafted nightly, reviewed like daily), English Dinvishesh source (English Wikipedia, pending until approved), Panchang adds Yamaganda, Gulika, Abhijit, Brahma muhurta and Moon sign. English Wikipedia feed format is from its documented REST API and a fixture, not a live call.
M10: opt-in Firebase Crashlytics/Analytics adapter (per-flavor config), iOS flavors/Podfile/fastlane/TestFlight job. Nothing iOS-related or Firebase-related has been run yet (docs/RELEASE.md).
M9: voice in the selected language from the server (Cloud TTS audio, optional, off by default) with automatic fallback to the on-device voice; see backend/firebase/README.md. Unverified against real Cloud TTS or on a device.
M8: dark theme, 200%-text/tap-target/contrast tests (fixed overflow in selectors and city dropdown), draft privacy policy, store listing and beta plan in docs/ (need your details and review).
M7: release pipeline (staging -> Firebase App Distribution, tag -> Play internal), release signing hooks, telemetry port with crash handlers; see docs/RELEASE.md. Needs your Firebase/Play accounts and secrets before it can run.
M6: morning notification (next 14 days scheduled locally from cached bundles, re-planned on app open and settings change), tap opens "Your Day" and speaks a summary with on-device TTS; permission and battery guidance in Settings. Not verified on a device yet (see below).
M5: Dinvishesh (curated + Marathi Wikipedia ingest, review UI, attribution in the app).
M4: forecast pipeline (draft, validate, review tool, publish-only-approved) and forecast card in the app.
M3: Panchang computed by `backend/panchang`, city selection, richer Panchang card.
M2: onboarding (language, rashi by choice or computed from birth details, notification time), profile storage, settings, delete-my-data.
M6 limits: the notification itself is silent text; the voice plays after the user taps it (a background app cannot reliably speak). Android uses inexact alarms, so delivery may drift a few minutes. Marathi voice depends on the phone having a Marathi TTS voice installed; if not, the app says so. Cloud-generated audio is a later step.
Not yet done: iOS schemes/flavors (needs Xcode on macOS), release/CD pipelines (M7), backend.
