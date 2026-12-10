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
Backend on Firebase (NOT in use; the Spring backend on the VPS is the real one, see docs/BACKENDS.md): shared API logic, Firestore stores, `api` function behind Hosting, nightly draft/ingest jobs, review tool against Firestore; see backend/firebase/README.md. Tested against a fake Firestore only.
Dev backend in Spring Boot (Java 17, Gradle wrapper) at `backend/spring`: serves `/v1/bundle`, `/v1/bundles`, `/v1/calendar` with the Panchang engine and festival rules ported to Java and checked against the Node engine by golden tests (820 Panchang days + 49 full responses must match exactly). Dev APK has a "Server address" field in Settings so one build can talk to a laptop on the same Wi-Fi.
M16: Spring backend content store + review: forecasts and Dinvishesh in a database (H2 dev, PostgreSQL via env, untested), only approved content served, validation port, token-protected review API and `/admin` page, nightly drafting (template text) as DRAFT, dev profile keeps auto-approval for demos. Verified end to end on H2 including restart persistence; PostgreSQL and AI drafting not done.

M17: Spring backend AI drafting + Wikipedia import: `ForecastProvider` (template | Anthropic Messages API via `bhakti.content.provider`), facts and prompts golden-tested against Node, per-rashi failure reporting with drafting outside transactions, Marathi/English Wikipedia importers (parsers golden-tested on the Node fixtures, polite client with 429 retry), admin import endpoint, optional 02:00 IST ingest, `validateItem` enforced on Dinvishesh approval. Verified against local stub servers only; live Anthropic and Wikipedia calls not run.

M18: Spring backend deployable: verified on real PostgreSQL 16 (migration, draft/approve, packaged jar), `/healthz` with DB check, Dockerfile, docker-compose (Postgres + service), CI smoke test on Postgres and image build. Dockerfile/compose not run locally (no Docker daemon).

M19: Spring review API hardening: per-reviewer tokens (`bhakti.admin.reviewers`), reviewer identity taken from the token for attribution, wrong-token lock-out (10 per 15 min per address), constant-work token comparison, startup refuses weak/malformed reviewer entries.

M20: Spring review-state backup/restore (`/admin/api/export`, `/admin/api/import`) with re-validation on restore, plus graceful shutdown.

M21: Review page covers the new features: Dinvishesh import, Backup tab (export/restore), draft failures and action results stay visible. Driven end to end in headless Chromium.

M22: Flutter 3.50.2 re-installed here: `flutter analyze` clean and all 75 app tests pass; new opt-in contract test runs the app's real parsers against a live backend (passes on Spring dev and the Node mock).

M23: l10n parity guard test (same keys and placeholders, real Marathi) and a CI `contract` job that runs the app's parsers against the Spring dev service. The CI job has not run yet.

M24: `docs/DEVICE_TEST.md`, a 30-minute first-run script for a real phone (backend, install, smoke table, adb commands, review-flow test, results table). Docs only; nothing in it has been run on a device.

M25: Spring public API caching: ETag/304 and 5-minute Cache-Control on `/v1/**` (errors and admin excluded), tested; app contract test still passes.

M26: Spring server-rendered voice: spoken script and content keys golden-tested against Node, file store + `/v1/audio/{key}.mp3`, `voice.audioUrl` in bundles when audio exists, admin render endpoint with cost cap and per-item failures, Google Cloud TTS client (stub-tested only).

M27: `scripts/check_openapi.py` validates a running backend against `docs/api/openapi.yaml` (every city, rashi and language, 14-day windows, 12 calendar months, error cases, each card payload against its typed schema). Spring: 990 documents, 0 problems; Node mock: 510, 0; a deliberately broken server is caught. Audio endpoint added to the spec; CI step added (not yet run in CI).

M28: Review status: `/admin/api/status` and a Status tab (review queues, per-day/week approved-rashi coverage with gaps flagged, provider, voice flag, last drafting/ingest runs). Tested, and checked in headless Chromium.

M29: `docs/BACKENDS.md`: Firebase (Node) vs Spring side by side, what has and has not been run for each, and a recommendation (Firebase for the beta, Spring as the dev server). All Node test suites re-run green.

M30: Firebase path run on the emulators for the first time. Found and fixed a deploy blocker: three shared modules (`dinvishesh/ingest.mjs`, `ingest-en.mjs`, `content/generate.mjs`) had a top-level `await` in their command-line block, which made `index.js` fail to load in Cloud Functions' trigger discovery (the emulator and `firebase deploy` load it with `require()`). Fixed, with a regression test. Then verified: API via Hosting rewrite (918 docs conform, smoke test passes), Firestore rules, review flow. Scheduled jobs and live services still untested.

M31: Emulator integration test for the Firebase jobs (`npm run test:emulator`, 8 steps): real stores, drafting/weekly/ingest/voice jobs and API against Firestore + Storage emulators with stubbed Claude/Wikipedia/TTS, plus Storage rules (public read of `voice/` only, no client writes or listing). Passes repeatedly and via `firebase emulators:exec`; new CI job added (not yet run in CI). Also confirmed by inspection that the Firestore queries are single-field equality, so no composite indexes are needed.
M15: Android home-screen widget (today's tithi or festival, rashi headline, next festival; picks the entry for the current date itself and flips after midnight). Fed by the same sync as the notifications, so it works with notifications off. iOS widget not built (needs a WidgetKit extension in Xcode). First real Android build done: see `scripts/build-apk.sh` (APKs are no longer kept in git, see `dist/README.md`).
M14: festival calendar: month view (`/calendar`, calendar icon on home) with festival and observance markers, backed by a new computed `/v1/calendar` endpoint; 15 more festivals (Makar Sankranti, Holi, Hanuman Jayanti, Akshaya Tritiya, Nag Panchami, Raksha Bandhan, Janmashtami, Anant Chaturdashi, Navratri, Dussehra, Vasubaras to Bhaubeej) tagged `festival`; optional evening-before reminders for festivals (off by default; planned with the morning notifications, also by the background job). Festival dates come from the same tithi rules as before and need astrologer review: Holi (computed 2 Mar 2026) and Dussehra (21 Oct 2026) are the two I am least sure of.
M13: launch readiness: app icon (generated by `design/make_icons.py`, placeholder artwork), splash, About screen (version, privacy policy link, feedback email, licences, disclaimer), bilingual privacy page template with a build script that refuses blank values, and `docs/LAUNCH.md` checklist. Privacy URL/email come from `PRIVACY_POLICY_URL` / `SUPPORT_EMAIL` in the flavor config. Icons and splash not seen on a device.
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
M32: store screenshots generated from the real app against the Spring backend (`app/test/screenshots`, opt-in). Found and fixed two bugs on the way: TodayScreen threw a StateError in dispose() when left without using the voice (regression test added), and Marathi forecasts contained Latin special-day names (now `specialsMr` in facts/templates/prompt, both backends, goldens regenerated). Not verified on a device.
M33: accessibility sweep: every screen (home, today, calendar, about, settings) in Marathi and English at 200% text on a 320x568 phone must not overflow (`app/test/accessibility_routes_test.dart`; checked that it fails on a 120px-wide screen). Found no layout bugs; tap-target and contrast guidelines are still only checked on home. Not verified on a device or with TalkBack.
M34: the same sweep now also runs Android tap-target (48dp), labeled-tap-target and text-contrast guidelines on every screen in both languages (calendar with a populated month). All pass, no UI changes needed. Flutter's guidelines don't cover TalkBack reading order or real device behaviour; not verified on a device.
M35: the screen sweep (overflow, tap targets, contrast at 200% text) now also runs in dark mode, asserting the dark theme is really applied. All pass. Dark mode on a device and TalkBack remain unchecked.
M36: the wall-clock to instant conversion for notifications is now a tested function (`zonedInstant`: India, London DST, New York spring-forward gap and fall-back repeat). Known limit, unchanged: the time zone is read at app launch and in each background run, so after a zone change notifications are re-planned at the next launch or background refresh (about a day), not instantly. Not verified on a device.
M37: closes the M36 limit: when the app resumes it re-reads the device time zone and re-plans the notifications if the zone changed (`refreshTimeZone`, `didChangeAppLifecycleState`; widget test with a mutation check). Still true: with the app fully closed, the background job re-plans on its next run (about a day). Not verified on a device.
M38: `backend/spring/deploy/`: install script, systemd unit, Caddyfile and env example for a plain-jar VPS deploy (plan: docs/DEPLOY_VPS.md). The jar was run from the generated env file on PostgreSQL 16 and bound to loopback only; `install.sh` itself has not been run on a real VPS.
M39: `backend/spring/deploy/backup.sh` + `restore.sh` + nightly systemd timer (pg_dump and the app's review export, 14-day retention, single-transaction restore). Restore round trip tested on PostgreSQL 16 with the real jar; the timer, off-site copy and the systemctl path are untested.
M40: `deploy/update.sh` (backup, install, restart, health check, automatic rollback) and a manual GitHub Actions workflow `deploy-vps.yml` that builds the jar and runs it over SSH. Rollback tested with the real jar and a fake systemctl; the workflow itself and real systemd have not run.
M41 (prepared, not run): no VPS was available, so I added `deploy/verify.sh` (checks a deployed URL from outside) and `deploy/FIRST_RUN.md` (ordered first-run checklist). verify.sh tested against the local jar over HTTP; HTTPS, redirect and closed-port checks and the real run are still untested.
Backend URL: `app/config/{dev,staging,prod}.json` now point at https://products.quantum-stack.com (the sandbox could not reach it, so it is unverified from here).
M42: UI refresh, items 1-5 of the UI/UX list. (1) Your Day hierarchy: date/tithi/festival hero, forecast first with a large headline, one icon row per area (work, money, wellbeing, relationships), caution in a callout; (2) Panchang card: labelled fact tiles, good times (green) and times to avoid (red) in separate boxes; (3) lucky colour as a swatch, lucky number as a badge (unknown colour names get a neutral dot, never a wrong colour); (4) Listen is a full-width 64dp button that becomes Stop with a "Playing" line; (5) saffron/cream/maroon theme with a warm dark mode, bundled Noto Sans Devanagari (SIL OFL, `app/assets/fonts`) with 16-17sp body text, and a drawn lotus motif. 24 new strings (en + mr; **Marathi wording needs a native reader's review**). The 200% text, tap-target and contrast sweep now uses a fully populated bundle on a tall screen so every card is checked. Screenshots re-rendered (10). Not verified on a device.
M43 (part 1): day-specific details. Home and the Your Day screen now share `DayView`: previous/next day, a date picker (1 year back, 3 ahead), a rashi picker (the profile's by default), a Today button, and a note when the backend has no approved forecast for that date (Panchang still shown). Calendar days are tappable and open that day. Spoken summary for another date has no good-morning and says "on this day". Home no longer uses `todayBundleProvider` (removed). Not verified on a device.
- M44: the morning notification fires at the exact chosen minute (when "Alarms & reminders" is allowed; Settings explains and links to it) and, with voice on, opens the app over the lock screen with the spoken summary playing. Unverified on a real device; OEM battery savers and Android 14 full-screen-intent limits may still show a plain notification (tap plays the voice).
- M45: Settings grouped (You / Reminders / Privacy) with a send-test-notification button; calendar days show a festival or observance icon plus a legend; friendlier offline state on the day view.
- M46: onboarding shows 'Step n of 3'; docs/ARCHITECTURE.md explains the infrastructure and where each kind of data is configured.
- M47: cached days are re-checked (15 min when the day had no forecast yet, 6 h otherwise), so a forecast you approve later shows up without reinstalling; offline still falls back to the cache.
- M48: pull down on the day view to fetch the latest from the server (works offline too: the cached day stays).
- M49: 'Share this day' button on the day view (date, tithi, special days, Rahu Kaal, forecast headline as plain text).
- M50: 'This week' screen (calendar-style icon on Home) with previous/next week and a note when the outlook isn't approved yet.
- M51: coming back to the app after 10+ minutes re-checks the open day and re-plans the morning notifications, so newly approved forecasts show up (and reach the notification text) without a manual refresh.
- M52: dev environment on the VPS (dev-run.sh, config/application.properties.example, docs/DEV_ENV_VPS.md) and a React admin UI plan (docs/ADMIN_UI_PLAN.md).
- M53: React admin UI (admin-ui/): sign-in, dashboard, review queue with approve/reject, desktop + phone. 10 unit tests and a Playwright run against the real jar passed.
- M54: the admin app is served by the jar at /admin (and /admin/); old page kept at /admin/legacy.html; scripts/build-admin-ui.sh + CI check keep the committed build current.
- M55: admin UI Browse (fix or take down any day/week entry) and Dinvishesh review screens.
- M56: admin UI History and Tools screens, accessibility scan (0 serious), old admin page removed; backend GET /admin/api/activity.
- M57: the backend serves the privacy policy at /privacy (needs BHAKTI_PRIVACY_OPERATOR / _EMAIL / _LOG_DAYS; 404 until set); verify.sh checks it.
- M58: docs/store/play-declarations.md: Play permission declarations, data-safety answers and the risk of the full-screen-intent permission.
- M59: prod build drops the full-screen lock-screen permission (FULL_SCREEN_REMINDER=false + prod manifest) and the unused advertising-ID permissions; dev/staging keep full-screen. Verified in the built prod APK.
- M60: scripts/preflight.sh checks launch readiness (prod config, permissions in the APK, version, signing, live server) and lists blockers.
- M61: scripts/marathi-review.py generates docs/MARATHI_REVIEW.md, a table of the 51 Marathi strings written since M41 for a native speaker to check.
- M62: onboarding polish: the system back button steps back instead of exiting, and a double tap on Finish saves only once.
- M63: home-screen widget hides empty lines and reads as one sentence to TalkBack (compiles in a debug build; not seen on a launcher).
- M64: deploy/verify.sh (with a reviewer token) warns which upcoming days lack fully approved rashi forecasts.
- M65: scripts/full-check.sh runs every suite plus the app contract tests against the real backend jar (strict and dev mode); all pass.
- M66: backend CI now also runs when admin-ui/ changes (before, an admin UI edit skipped the tests and the stale-build check).
- M67: app CI also runs when the API contract (docs/api) changes, since its contract tests depend on it.
- M68: the admin UI build script (and so CI) now runs the linter; it reports only three harmless dev-reload warnings.
- M69: Settings has a "Text size" choice (Normal / Large / Extra large) that enlarges all text on top of the phone setting, capped at 2x; Marathi labels added to the review sheet.
- M70: fresh staging APK built and delivered (no code change).
- M71: Settings has an "Appearance" choice (Same as phone / Light / Dark); Marathi labels added to the review sheet.
- M72: when the server is unreachable and an older saved copy is shown, the day screen says "You are offline" and when that copy was saved.
- M73: fresh staging APK with M71 and M72 built and delivered (no code change).
- M74: docs/PENDING_PLAN.md brought up to date (it still said "as of M50").
- M75: the Firebase backend is marked "not in use" in its README and the main README, with the steps to retire it.
- M76: dependency check: admin UI has 0 known vulnerabilities; app packages go_router 18.2.0, material_ui 1.13.0 and two others updated within their ranges (analyze and all tests pass).
- M77: no change (Spring Boot 3.5.16 is already the newest 3.5 release).
- M78: the calendar says "You are offline" when it shows a saved month because the server could not be reached.
- M79: the week screen shows the same "You are offline, saved on ..." notice as the day screen (shared OfflineNotice widget).
- M80: fresh staging APK with M74–M79 built and delivered (no code change).
- M81: docs/DEVICE_TEST.md rewritten for the staging APK and the VPS, with checks for the newer features (13 steps plus a results table).
- M82: removed the stale 22 MB dev APK from git (builds are delivered in chat or by CI); dist/README.md updated and APKs git-ignored.
- M83: scripts/secret-scan.sh fails if key material, signing files, real env files or token formats are tracked; run first by scripts/full-check.sh. The repo is clean today.
- M84: browser security headers on every response (nosniff, no framing, no referrer) and a content security policy on /admin; admin UI re-tested in a real browser against the jar. Also fixed two timing/name problems in the admin e2e test itself (it did not wait for the Browse page before typing a date, and assumed the reviewer was called Asha).
- M85: deploy/verify.sh checks that the admin page carries the security headers and CSP (it fails on the older jar and passes on the new one), so a proxy that strips them is noticed.
- M86: deploy/README.md explains adding HSTS in the proxy (optional, untested against a real Caddy); verify.sh WARNs on HTTPS targets until it is there.
- M87: tried malformed requests against the running jar (bad dates, rashis, cities, huge ranges, path tricks): all clean 4xx, no 500s or logged errors; locked in as BadInputTest.
- M88: the public API now rejects dates and months outside 1950–2100 with a 400 (before, any year up to 9999 was computed); documented in openapi.yaml, covered by tests.
- M89: deploy/dev-run.sh rotates its log at each start (over 20 MB moves aside; moved-aside logs older than BHAKTI_PRIVACY_LOG_DAYS are deleted), so the nohup log cannot grow forever or outlive the retention the privacy page states.
- M90: `dev-run.sh rotate` rotates the log while the server runs (copy and empty in place), for a daily cron entry; documented in deploy/README.md. Tested with a live writer.
- M91: PRIVACY_POLICY_URL set to https://products.quantum-stack.com/privacy in prod and staging config (the page answers 404 until BHAKTI_PRIVACY_* are set on the server). Preflight now has one blocker left in the config: SUPPORT_EMAIL.
- M92: store listing text (Marathi and English) now mentions the week outlook, calendar, widget, sharing, large text, dark mode and offline use; notes updated (privacy URL set, screenshots predate the newer settings).
- M93: removed a database file that `scripts/full-check.sh` had committed by accident in M65 (dev-profile forecasts only); the script now uses an in-memory database, and data/ and *.mv.db are git-ignored. Full check re-run: passes and leaves the tree clean.
- M94: untracked a generated Gradle problems report (app/android/build/...) that had been committed by accident, and git-ignored that folder. Nothing else generated is tracked.
- M95: a small CI workflow (hygiene.yml) runs scripts/secret-scan.sh on every pull request and push to main (not yet run in GitHub Actions).
- M96: PostgreSQL on localhost (user and database "bhakti") is now the default for the VPS dev setup: deploy/setup-postgres.sh creates them and writes the env lines, tested against a real PostgreSQL 16 (fresh install, rerun, jar start with Flyway, moving data over from H2). The jar build now fails if the admin UI is missing from it; `-PadminUi=build` rebuilds the UI from source in the same Gradle build. Found and fixed my own bug on the way: the first version of that flag was always on.
- M97: every frontend points at https://products.quantum-stack.com: the app configs (dev/staging/prod) and a new built-in default for builds without a config file, the admin UI (relative URLs, so it always uses the server that served it; its dev proxy now defaults to the real backend). The bare address `/` now redirects to the admin UI (HomeController, relative Location, robots.txt keeps crawlers out of /admin and /v1). Covered by tests, a real-browser check and a new verify.sh check.
- M98: configuration by properties, no environment variables: `application.properties` now holds literal defaults (PostgreSQL on localhost, user and database `bhakti`, server on 127.0.0.1:8787); secrets and per-machine settings go in a git-ignored `config/application.properties` next to the jar (template: `deploy/config/application.properties.example`). `dev-run.sh`, `setup-postgres.sh --properties`, `install.sh`, `bhakti.service`, `backup.sh`, `restore.sh`, `update.sh`, Docker (native relaxed names, listens on 0.0.0.0), CI and the docs use the property names. Replaced: PORT, REVIEW_TOKEN, REVIEWERS, BHAKTI_PROVIDER, ANTHROPIC_API_KEY, BHAKTI_DRAFTING, BHAKTI_INGEST, BHAKTI_CONTACT, /etc/bhakti.env. Not run on the real VPS, systemd or Docker.
- M99: vrat reminders: a second Settings switch (off by default) sends the 20:00 evening-before reminder for recurring vrats (Ekadashi, Sankashti, Pradosh, Amavasya, Purnima), next to the existing festival switch; a day with both gets one notification. Marathi strings added (to be native-reviewed). Unit-tested plan, setting persistence; not yet seen on a phone.
- M100: daily prayer card: every day's bundle carries a `devotion` card (API v1, last in the list): the deity of the weekday (Shiva Mon, Ganesha Tue, Vitthal Wed, Datta Thu, Lakshmi Fri, Hanuman Sat, Surya Sun) with a short traditional mantra and a one-line meaning in Marathi or English, from `data/devotion.json` (no database or approval step; public-domain mantras). The app shows it on Today and the day views. Old apps ignore the unknown card. Openapi schema and check_openapi.py updated; tests for the card, the data and the parser. The mantra and Marathi lines still need a native/priest check; audio and full aarti texts are not included.
- M101: calm streak: the day screen for today notes (on the phone only, nothing sent) that you looked at it, and from two days in a row shows one quiet line ("N days with Bhakti in a row" / Marathi) under the Listen button; it counts consecutive days ending today or yesterday, so one missed morning is not punished by the line vanishing before you open the app. No badges, no reminders about it. Unit and persistence tests; Marathi line needs the native check.
- M102: monthly outlook: a third forecast period `month` (keyed by the first of the month, e.g. 2026-12-01) next to day and week: template wording from the Chandra bala counts and the month's special days, or Claude drafts with a monthly prompt addendum (`data/monthly-prompt.txt`; `prompts.json` is now tracked, it was generated and git-ignored so a fresh clone could not use the Claude provider); nightly drafting also drafts this and next month (`bhakti.content.drafting.months=2`); same review flow in the admin API and the React admin (Month in Browse and Draft now; the dashboard coverage list still shows days and weeks only); a new `rashi_monthly` card in the bundle (OpenAPI schema added) shown in the app after the weekly card. Never served until a reviewer approves it. Backend, admin UI and app tests added; Marathi title needs the native check.
- M103: muhurat finder: `GET /v1/muhurat?date&activity=venture|vehicle|home|education&days=1..60` rates each day good/fair/avoid from the sunrise tithi, nakshatra and weekday (simplified general rules in `data/muhurat.json`, no database), lists the reasons in Marathi or English, the times to avoid (Rahu Kaal, Yamaganda, Gulika) and a clear time window (Abhijit when it is clear). The app has a clock icon on Home opening a screen with the four activities, a favourable-days-only switch, expandable days and the disclaimer. OpenAPI path and contract script updated; tests for the numbers (against the Panchang names), ratings over a year, the time windows never overlapping the avoid times, the endpoint and its bad inputs, and the screen. The rules are the developer's simplification, NOT yet reviewed by an astrologer: review `data/muhurat.json` before launch (it is plain data).
- M104: family and friends: up to 6 people (name and rashi) can be added in Settings; the day screen then shows chips (Me and each name) to read their forecast, and the spoken greeting uses the chosen person's name. Saved on the phone only inside the profile (so Delete my data removes them), the server still only sees a rashi per request; privacy text updated. Notifications and the widget stay for you. Tests for save and old-data, add/remove/cap in Settings, and the chips. The privacy page needs the legal read again.
- M105: premium groundwork, nothing locked: one file (`features/premium/entitlements.dart`) lists which features a paid plan would cover (monthly outlook, muhurat finder, family profiles) and a single `canUse(feature)` check guards their entry points (the monthly card, the muhurat screen, adding family). Build flag `PREMIUM_ENFORCED` is false in dev, staging and prod, so everyone has everything; with it on and no purchase, the entry points show a calm 'not available yet' notice. No billing, no purchase screen, no prices: a Play Billing integration only has to set the premium state. Tests for the rule, the default and the gate.
- M106: the phone speaks the morning update by itself. New Settings choice 'Morning voice': tap the notification (default, as before), speak at the set time, or speak on the first unlock after it. A small local Android plugin (`app/packages/bhakti_speaker`) arms an exact alarm (inexact fallback), starts a short media-playback foreground service that uses the phone's text-to-speech in the app language, re-arms after reboot, and registers an unlock receiver for the unlock mode. Dart side plans the spoken entries (`planSpoken`) and is unit-tested; the native side builds but is NOT verified on a device. Play: foreground-service declaration added to `docs/store/play-declarations.md`.
- Test logins (profile `seed`): add `seed` to `spring.profiles.active` (e.g. `dev,seed`) and `/admin` accepts two PUBLIC tokens, `admin-seed-2026-test` (recorded as Admin) and `reviewer-seed-2026-test` (recorded as Reviewer). The tokens are in the repository, so use them for testing only, then drop `seed` and set real `bhakti.admin.reviewers`. A warning is logged on every start while it is on. Without the profile nothing changes (API stays off until a token is set).
