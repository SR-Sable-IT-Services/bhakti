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

## Status

M0 scaffold: app skeleton, Android flavors, lint, i18n, PR CI.
Not yet done: iOS schemes/flavors (needs Xcode on macOS), release/CD pipelines (M7), backend.
