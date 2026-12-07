# Releasing

| Trigger | Result |
|---|---|
| PR | `app-ci.yml`: format, analyze, test, dev debug APK |
| Merge to `main` | `cd-staging.yml`: signed staging APK -> Firebase App Distribution (`internal-testers`) |
| Tag `vX.Y.Z` | `release.yml`: signed prod AAB -> Play **internal** track as a draft; promote manually in Play Console |

Version name comes from the tag (`v1.2.0` -> `1.2.0`); build number is the
workflow run number (staging name is `1.0.<run>`).

## One-time setup (needs your accounts; none of this exists yet)

1. **Upload keystore** (keep it safe, losing it blocks updates):
   `keytool -genkey -v -keystore bhakti.jks -keyalg RSA -keysize 2048 -validity 10000 -alias bhakti`
   Base64 it: `base64 -w0 bhakti.jks`.
2. **GitHub repository secrets**
   - `BHAKTI_KEYSTORE_B64`, `BHAKTI_KEYSTORE_PASSWORD`, `BHAKTI_KEY_ALIAS`, `BHAKTI_KEY_PASSWORD`
   - `FIREBASE_APP_ID_STAGING`, `FIREBASE_SERVICE_ACCOUNT_JSON` (Firebase project with an Android app `com.sablesit.bhakti.staging`, and a tester group `internal-testers`)
   - `PLAY_SERVICE_ACCOUNT_JSON` (Play Console API access; app `com.sablesit.bhakti` created, first AAB uploaded by hand once)
3. Put the real URLs in `app/config/staging.json` and `app/config/prod.json`. The release workflow refuses a prod URL containing `invalid`.
4. Local signed builds: copy the same four values into `app/android/key.properties` (git-ignored): `storeFile`, `storePassword`, `keyAlias`, `keyPassword`.

## Crash reporting and analytics

The app talks to a `Telemetry` port (`lib/core/telemetry`). Today it prints to
the debug console. Uncaught errors are already routed to it. To go live:
create the Firebase project, add `firebase_core`, `firebase_crashlytics`,
`firebase_analytics`, the per-flavor `google-services.json`, and implement
`Telemetry` with them (a small adapter, no other code changes).
Rules: only `AppEvent` values may be sent, parameters must not contain name,
birth details, rashi or city. Add a privacy-policy line and a consent/opt-out
before enabling (M8).

## Not done
- iOS: flavors/schemes, signing (fastlane match), TestFlight upload; needs a Mac.
- The workflows have not run: they need the secrets above and a first push to `main`.
