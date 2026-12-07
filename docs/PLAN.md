# Bhakti (working name) — Flutter App Plan

Daily Jyotish + Panchang companion in Marathi / Hindi / English. Personalised by the user's rashi, delivered as a morning notification with a short voice message.

Status: **draft v1 for review.** Section 12 lists the decisions I need from you.

---

## 1. Product scope (v1)

| # | Feature | Summary |
|---|---------|---------|
| F1 | Onboarding / registration | Name, language, birth date, birth time (optional), birth place (optional), **rashi** (auto-computed from birth details, or picked manually), notification time. |
| F2 | Today for me | Rashi-based daily prediction: overall, good-for-you (lucky colour/number/time), caution, short guidance. Weekly and monthly later. |
| F3 | Today's Panchang / special | Tithi, nakshatra, yoga, karana, sunrise/sunset, rahukaal, shubh muhurat, special days (Chaturthi, Sankashti, Ekadashi, Pradosh, festivals, Amavasya/Purnima). |
| F4 | Dinvishesh (दिनविशेष) | "This day in history" in Marathi style: events, births, deaths, festivals for today's date. |
| F5 | Morning voice notification | Notification at the user's configured time; opening/tapping plays a spoken summary (Marathi/Hindi/English) of the items they enabled. |
| F6 | Settings | Language, rashi/birth details, notification time, which sections to include in the voice message, voice on/off, location. |

Out of scope for v1 (architecture must allow later): kundali/chart, matchmaking, panchang calendar month view, festival reminders, aarti/mantra audio library, widgets, subscriptions, social/sharing.

## 2. Hard truths that shape the design

1. **"Notify as soon as he picks up the phone" is not reliably possible.** iOS gives apps no unlock event. Android has `ACTION_USER_PRESENT`, but it only works while the app process is alive and is throttled by battery optimisation on most OEMs. **Plan:** a scheduled morning notification at the user's chosen time (works on both platforms). On Android, add an optional "deliver on first unlock after wake time" mode as a later experiment, not a v1 promise.
2. **A notification cannot play a long voice message by itself.** Notification sounds are limited (~30 s on Android, ~30 s on iOS, bundled in app). **Plan:** the notification shows the text summary and sounds a short chime; tapping it (or an in-notification "Play" action on Android) opens the app on a "Your Day" screen and plays the voice message. Optional later: Android-only auto-play via a foreground service.
3. **Content licensing and accuracy.** Panchang is computed astronomy (accurate and defensible). Rashi predictions are editorial content — they need a licensed source or our own reviewed content. Show a "for guidance/entertainment" disclaimer.
4. **Panchang depends on location** (sunrise defines the tithi at "today"). Ask for city, not precise GPS.

## 3. Architecture

```
┌────────────────────────── Flutter app (Android + iOS) ──────────────────────────┐
│ Presentation (screens, widgets, Riverpod controllers)                            │
│ Domain (entities, use-cases)                                                     │
│ Data (repositories → remote API | local DB | secure/prefs)                       │
│ Services: Notifications · Audio/TTS · Location(city) · Analytics · Remote Config │
└──────────────────────────────────────────────────────────────────────────────────┘
                 │ REST (HTTPS, JSON)                    ▲ FCM push / data msg
                 ▼                                       │
┌──────────────────────────── Backend (daily/weekly jobs) ─────────────────────────┐
│ API  · Scheduler · Panchang ingest · Horoscope ingest/generate · Dinvishesh ingest│
│ Audio generation (TTS → object storage/CDN) · Push fan-out (FCM)                 │
│ DB: PostgreSQL (or Firestore)                                                    │
└──────────────────────────────────────────────────────────────────────────────────┘
```

Key principle: **the app is a thin, cache-first client.** The backend pulls/computes content on a schedule (daily for Panchang & Dinvishesh, daily + weekly for rashi predictions), normalises it, and the app downloads a small "daily bundle" per (date, language, rashi, location). The app caches the next 7 days locally so it works offline and so the morning notification can be scheduled locally without the network.

### Flutter stack (recommended)

| Concern | Choice | Why |
|---|---|---|
| Structure | Feature-first, clean layering (`presentation / domain / data`) | Easy to add features later without touching old ones |
| State / DI | Riverpod (+ code-gen) | Testable, compile-safe |
| Navigation | go_router | Deep links from notification taps |
| Networking | dio + retrofit/openapi-generated client, freezed + json_serializable | Typed API, shared contract |
| Local storage | Drift (SQLite) for cached bundles; shared_preferences / flutter_secure_storage for settings | Offline-first |
| Notifications | firebase_messaging + flutter_local_notifications (+ timezone) | Push for server-driven, local for scheduled morning alert |
| Voice | Primary: server-generated audio (cloud TTS, mr/hi/en) played via just_audio; fallback: on-device `flutter_tts` | Cloud voices sound far better in Marathi; fallback keeps offline working |
| i18n | `flutter_localizations` + ARB, locales `mr`, `hi`, `en` | Marathi-first |
| Analytics/crash | Firebase Analytics + Crashlytics | Free, quick |
| Config | Firebase Remote Config for feature flags (future features hide behind flags) | |
| Lint/format | `very_good_analysis` or `flutter_lints` strict | |

### Extensibility ("many features will be added")
- Each feature lives in `lib/features/<name>/` and registers itself as a **"daily card"** (id, title, builder, voice-script provider). Home screen and the voice message are assembled from the list of enabled cards, so a new feature (e.g. "Today's mantra") = one new folder + one registration line + a backend content type.
- Backend returns `cards: [{type, version, payload}]`; unknown types are ignored by older app versions (forward compatible).

## 4. Data model (core)

- `UserProfile`: id, name, language, birthDate, birthTime?, birthPlace?, rashi, nakshatra?, notificationTime, timezone, enabledCards[], voiceEnabled.
- `PanchangDay`: date, locationKey, tithi, paksha, nakshatra, yoga, karana, sunrise, sunset, rahukaal, marathiMonth, specials[] (festival/vrat with i18n names + short description).
- `RashiPrediction`: date|week, rashi, language, sections{overall, career, money, health, relations}, lucky{colour, number, time}, caution, source, reviewedAt.
- `Dinvishesh`: date, language, items[{type: event|birth|death|festival, year, text, sourceUrl}].
- `AudioClip`: date, language, scope(rashi|generic), url, duration, script.
- `DailyBundle` = the above for one (date, language, rashi, location) — the unit the app downloads.

## 5. Backend plan

Decision needed (Section 12). Recommended: **small Python (FastAPI) or Node service + PostgreSQL on Cloud Run**, scheduled with Cloud Scheduler; FCM for push. If you prefer zero servers: Firebase (Firestore + Cloud Functions + Scheduler) works for v1 and is cheaper to start.

Jobs:
- **Daily 02:00 IST** — compute/ingest Panchang for the next 7 days per supported city; ingest Dinvishesh for next 7 days.
- **Daily/Weekly** — fetch or generate rashi predictions (12 rashis × 3 languages), run a review/approve step, then publish.
- **After publish** — render voice script → TTS → store audio on CDN.
- **Morning push (optional, for users on server-driven mode)** — FCM data message at each user's time-zone/time bucket.

Panchang source options: (a) compute with Swiss Ephemeris/Drik algorithms (accurate, no per-call cost; check AGPL/commercial licence), (b) paid API such as Prokerala / similar. Predictions: (a) licensed content, (b) astrologer-authored, (c) LLM-assisted drafts with human review. Dinvishesh: Marathi Wikipedia / Wikidata "on this day" plus curated Marathi festivals; verify licence (CC BY-SA attribution).

## 6. Notification & voice flow

1. At onboarding the user picks a time (default 07:00) and grants notification permission (Android 13+ / iOS prompt, with a pre-permission explainer screen).
2. App schedules the next 7 mornings as **local notifications** (exact alarm on Android via `SCHEDULE_EXACT_ALARM` / inexact fallback; handle OEM battery killers with an in-app guidance screen).
3. Each notification body = the user's rashi headline + today's special (e.g. "आज संकष्टी चतुर्थी").
4. Tap → deep link `/today?autoplay=1` → "Your Day" screen plays the voice message (script assembled from enabled cards) and shows the same content as text.
5. Background refresh (WorkManager / BGTaskScheduler) tops up the 7-day cache and reschedules notifications; FCM data message can force a refresh.
6. Voice fallback chain: cached server audio → on-device TTS (if mr/hi/en voice installed) → text only.

## 7. Screens (v1)

Splash → Language → Onboarding (profile, rashi, notification time, permissions) → **Home** (Today for you · Panchang · Dinvishesh cards) → Your Day (voice player) → Settings. Marathi-first, large type, light/dark, accessible.

## 8. Environments

- **Flavors:** `dev`, `staging`, `prod` (Android productFlavors + iOS schemes; different app IDs, icons, Firebase projects, API base URLs).
- **Config:** `--dart-define-from-file=config/<env>.json` (non-secret values only). Secrets live in CI secret store and Fastlane, never in the repo.
- **Toolchain pinning:** FVM (`.fvmrc`) so every developer and CI uses the same Flutter version; Java 17, Xcode version pinned in CI.
- **Repo layout:**
  ```
  bhakti/
    app/                 # Flutter app
    backend/             # API + jobs (if in-repo)
    docs/                # this plan, ADRs, API contract (OpenAPI)
    .github/workflows/
    fastlane/
  ```

## 9. CI/CD (GitHub Actions + Fastlane)

| Trigger | Pipeline |
|---|---|
| Pull request | `flutter pub get` → `dart format --set-exit-if-changed` → `flutter analyze` → unit/widget tests with coverage → build debug APK (dev flavor) → upload artifact. Cached pub/Gradle. |
| Merge to `main` | Above + build **staging** AAB/IPA → Firebase App Distribution (internal testers). |
| Tag `v*.*.*` | Build **prod** → Play Console **internal track** (Fastlane supply) and **TestFlight** (Fastlane pilot); manual promote to production. Auto version/build number from tag + run number. |
| Nightly | Integration tests on emulator; dependency update PRs via Dependabot/Renovate. |
| Backend | Separate workflow: lint/test → container build → deploy staging on merge, prod on tag (Cloud Run). |

Signing: Android keystore and Play service-account JSON in GitHub Secrets; iOS via Fastlane `match` (private cert repo). iOS builds need a macOS runner. Codemagic is a fine alternative if you'd rather not manage Apple signing yourself.

## 10. Quality

- Unit tests for domain + repositories; golden/widget tests for key screens (mr/hi/en); one integration test for onboarding → home.
- Contract tests against the OpenAPI spec; mock server for the app in dev.
- Notification scheduling logic isolated behind an interface so it's unit-testable (timezone/DST, reschedule on boot, on language change).
- Privacy: birth details are personal data — store minimal, TLS only, allow "delete my data", publish a privacy policy (required by both stores); Data Safety form (Play) and privacy labels (App Store).

## 11. Milestones

| M | Deliverable | Rough size |
|---|---|---|
| M0 | Repo scaffold, flavors, lint, FVM, CI (PR checks + debug build), i18n skeleton | 3–4 days |
| M1 | Backend skeleton + OpenAPI contract + mock data; app networking + cache layer | 1 wk |
| M2 | Onboarding + profile + rashi picker/calculator + settings | 1 wk |
| M3 | Panchang feature (backend ingest + app screen + specials) | 1–1.5 wk |
| M4 | Rashi predictions (content pipeline + app screen) | 1 wk |
| M5 | Dinvishesh feature | 3–4 days |
| M6 | Notifications + voice message (local scheduling, deep link, audio pipeline, TTS fallback, OEM battery guidance) | 1.5 wk |
| M7 | CD to Firebase App Distribution / TestFlight / Play internal; crash + analytics | 3–4 days |
| M8 | Polish, accessibility, store listing, privacy policy, closed beta → release | 1–2 wk |

Estimates assume one developer; M3/M4/M5 can run in parallel with a second person.

## 12. Decisions needed from you

1. **App name / app ID** (e.g. `com.<yourorg>.bhakti`) — needed for flavors and store setup. Placeholder is fine for now.
2. **Platforms:** Android + iOS both from day 1, or Android first? (iOS needs an Apple Developer account, $99/yr.)
3. **Backend:** Firebase-only (fastest) vs. own service on Cloud Run/Postgres (more control)? I recommend Firebase for v1 if you have no strong preference.
4. **Prediction content source:** licensed provider, your own astrologer, or LLM-drafted with human review? This is the biggest non-technical dependency.
5. **Panchang source:** self-computed (Swiss Ephemeris) or paid API?
6. **Voice:** is a good cloud TTS voice (Marathi) acceptable, or do you want a recorded human voice? Recorded is higher quality but only practical for generic content, not per-rashi daily text.
7. **Notification expectation:** accept "scheduled morning notification + tap to play" instead of true "on phone pick-up"? (Section 2.)
8. **Sign-in:** anonymous profile on device only, or login (phone OTP / Google) so data syncs across devices? Device-only is simplest for v1.
9. **Monetisation** (ads / subscription / free) — affects architecture only slightly now, but good to know early.
10. **Languages for v1:** Marathi + English, or Marathi + Hindi + English?

## 13. Next step

Once you confirm (or accept my defaults: Android+iOS, Firebase, Marathi+English, device-only profile, cloud TTS, scheduled notification), I'll start **M0**: scaffold the Flutter app with flavors, lint, FVM, i18n and the GitHub Actions PR pipeline.
