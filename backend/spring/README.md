# Bhakti dev backend (Spring Boot, Java 17)

The same public API as `docs/api/openapi.yaml` (`/v1/bundle`, `/v1/bundles`,
`/v1/calendar`), as a Spring Boot 3 service built with the Gradle wrapper.
Panchang, festivals, forecast text and Dinvishesh are computed/served locally,
so the app shows real content with nothing else running.

```bash
./run-dev.sh            # starts on :8787 and prints the addresses to use
./gradlew test          # unit + golden tests
./gradlew bootJar       # build/libs/bhakti-backend-0.1.0.jar (java -jar ...)
```

Needs a JDK 17 or newer to run Gradle (code compiles for Java 17: `--release 17`).

## Using it from the app
- **Android emulator:** nothing to do; the dev build defaults to `http://10.0.2.2:8787`.
- **Phone on the same Wi-Fi:** run `./run-dev.sh`, then in the dev app open
  Settings → *Server address (test builds only)* and type `http://<your computer's IP>:8787`.
  Allow port 8787 through your computer's firewall if needed.

## How it stays correct
The Node services in `backend/panchang`, `backend/content` and
`backend/dinvishesh` remain the reference. `scripts/export-data.mjs` copies
their names, cities, wording and curated Dinvishesh into `src/main/resources`
and writes **golden outputs** (820 Panchang days across cities, plus 49 full
API responses). The Java tests require byte-for-byte equal JSON, so a change to
a festival rule in Node fails the Java build until it is ported:

```bash
node scripts/export-data.mjs   # after changing the Node side; commit the result
```

## Content store and review (M16)
Forecasts and Dinvishesh live in a database (Flyway migration `V1__content.sql`).
The public API serves **only approved** content; a draft, edited or rejected
entry is invisible. Panchang is always computed.

| Mode | How | Forecasts |
|---|---|---|
| Dev (default for `run-dev.sh`) | profile `dev` | template text generated on demand and auto-approved as `dev-auto` |
| Review workflow | no profile, `bhakti.admin.token` set | nothing public until a reviewer approves |

- **Database:** PostgreSQL on localhost (user and database `bhakti`) by default; H2 only for tests. To point elsewhere set
  `spring.datasource.url=jdbc:postgresql://host/db`, `spring.datasource.username`,
  `spring.datasource.password`. Verified on PostgreSQL 16 (migration, drafting, review flow, packaged jar).
- **Review page:** open `/admin`, enter the `bhakti.admin.token` (12+ characters; with no token the
  review API answers 503 and stays off) and your name. Pick a day or a week (its Monday),
  *Draft this period*, then edit / approve / reject each rashi. Validation (banned phrases,
  length, script, lucky number) blocks approval until fixed; any edit returns the entry to draft.
  The Dinvishesh tab approves or rejects pending items.
- **API** (Bearer token): `GET /admin/api/entries?period=day|week&key=YYYY-MM-DD`,
  `GET /admin/api/entries/pending`, `PUT|POST .../entries/{period}/{key}/{rashi}[/approve|/reject]`,
  `POST /admin/api/draft {period,key,force}`, `GET /admin/api/dinvishesh?status=pending`,
  `POST /admin/api/dinvishesh/{id}/approve|reject`, `POST /admin/api/dinvishesh/import`.
- **Nightly drafting:** `bhakti.content.drafting.enabled=true` drafts the next 7 days and 2
  weeks at 01:30 IST as DRAFT, never overwriting existing entries. A rashi that fails is
  reported (`failed` in the draft response, logged by the job) and the others still run; re-run
  to retry it. Provider calls happen outside database transactions.

## AI drafting and Wikipedia import (M17)
- **AI provider:** `bhakti.content.provider=anthropic` with `bhakti.anthropic.api-key` (model `bhakti.anthropic.model`,
  default `claude-opus-5-5`) drafts through the Messages API with the same prompts, JSON schema
  and grounding facts as the Node service (`FactsBuilder` is golden-tested against
  `facts.mjs`; prompts are exported by `scripts/export-data.mjs`). Refusals, truncation and bad
  JSON are errors, never partial content. Output is always a DRAFT for a person to approve; the
  dev auto-approve path keeps using the template text. The Node client uses a beta
  server-side-fallback option that is **not** sent here.
  **Unverified against the live API** (request shape is tested only against a local stub): try
  one draft with your key and check the result before relying on it.
- **Wikipedia importers:** `POST /admin/api/dinvishesh/import {monthDay:"MM-DD", source:"mr|en|both"}`
  adds PENDING items from Marathi Wikipedia (wikitext) and the English "On this day" feed
  (CC BY-SA 4.0, attribution kept on each item). Needs `bhakti.wikimedia.contact` (URL or email) for the
  User-Agent; 429/`Retry-After` is honoured. `bhakti.content.ingest.enabled=true` imports the
  next 3 days at 02:00 IST. Parsers are golden-tested against the Node ones on the same fixtures.
  Approving an item now runs the Node `validateItem` checks (kind, year, length 220, script).
  Not run against the live Wikipedia from here.
- Curated Dinvishesh is loaded as approved at startup (git review is its approval).

## Status (M28)
`GET /admin/api/status?days=7` and the **Status** tab of `/admin` show what needs attention: forecasts
and Dinvishesh waiting for review, how many of the 12 rashis are approved for each of the next days
and weeks (days where users would see no forecast are flagged), the draft provider, whether server
voice is on, and when the drafting and ingest jobs last ran and how they went. Job history is in
memory and resets on restart; "today" is the date in India.

## API conformance (M27)
`python3 scripts/check_openapi.py http://localhost:8787` (needs `pyyaml`, `jsonschema`) validates
responses against `docs/api/openapi.yaml`; see the root README. Run it after changing any response.

## Server-rendered voice (M26)
Optional, off by default. With `bhakti.voice.enabled=true`, a bundle gets `voice.audioUrl` only when
the audio for exactly that text already exists; otherwise the app speaks with the on-device voice.
- The spoken script and its content-address key are golden-tested against the Node service
  (48 bundles, with and without a voice name), so the Node and Spring services would share files.
- Audio is stored as `<key>.mp3` in `bhakti.voice.dir` (default `./data/audio`; use a persistent
  volume) and served at `GET /v1/audio/{key}.mp3` with a one-year immutable cache.
- `POST /admin/api/voice/render {from?, days?, locations?, maxNew?}` renders missing audio for
  approved days (default 7 days, Pune, at most 300 new files per call as a cost guard; failures are
  listed and the rest continue). Needs `bhakti.voice.google-api-key` (Cloud Text-to-Speech API
  key); voice names via `bhakti.voice.name.mr|en`. `bhakti.public-base-url` sets the URL base used in
  `audioUrl` (default: the request's own address; set it behind a proxy).
- The Cloud TTS call follows the Node client's request shape, using an API key header instead of an
  OAuth token. **Not run against the live service**; tested with a stub. Audio is MP3 for the app's player.

## HTTP caching (M25)
Public `GET /v1/**` responses carry an `ETag` (revalidate with `If-None-Match` for a 304) and
`Cache-Control: public, max-age=300` (`bhakti.http.max-age-seconds`, 0 turns it off); errors and
`/admin/api/**` are never cached. Five minutes is deliberate: a reviewer's edit should reach users
quickly. A CDN in front can use this to absorb the morning peak; not tested behind a real CDN.

## App contract test (M22)
`app/test/contract/backend_contract_test.dart` runs the Flutter app's own API client and parsers
against a live backend: all 12 rashis x 2 languages x 3 cities, a 7-day window, and 12 calendar
months. `BHAKTI_API=http://localhost:8787 BHAKTI_EXPECT_FORECASTS=1 flutter test test/contract`
(passes against the Spring dev profile; against the Node mock set no `EXPECT`, since it
correctly omits forecasts with no reviewed content). Skipped when `BHAKTI_API` is unset.

## Review page (M21)
`/admin` has three tabs: **Forecasts** (draft, edit, approve, reject; draft failures shown),
**Dinvishesh** (import Wikipedia candidates for a day, approve or reject) and **Backup**
(download an export, restore a file). Checked in a headless browser against a stub Wikipedia
server (draft, approve, import, item approve, export, restore); not tested on other browsers.

## Backup and restore (M20)
- `GET /admin/api/export` downloads all forecast entries and Dinvishesh items (statuses, reviewers
  and history included) as one JSON document; `POST /admin/api/import[?overwrite=true]` restores
  it. Existing rows are kept unless `overwrite`. Restore re-validates: an entry only comes back
  APPROVED if it still passes today's checks; bad rows are listed under `rejected`, not imported.
  Take an export before upgrades or database moves (for example H2 to PostgreSQL). It is a
  review-state backup, not a replacement for database backups.

## Deploying (M18)
- `GET /healthz` returns 200 `{"status":"ok"}` only while the database answers (503 otherwise).
- `docker compose up --build` (in this folder, with `POSTGRES_PASSWORD` and `bhakti.admin.token` set)
  starts PostgreSQL plus the service in review mode with nightly drafting on. Optional:
  `bhakti.content.provider=anthropic`, `bhakti.anthropic.api-key`, `bhakti.wikimedia.contact`, `bhakti.content.ingest.enabled=true`.
- **The Dockerfile and compose file have not been built or run** (no Docker daemon in the
  authoring environment); CI builds the image and smoke-tests the jar on PostgreSQL.
- **Reviewer accounts (M19):** set `bhakti.admin.reviewers=Asha=<token>,Ravi=<token>` (tokens 12+ characters) so
  each reviewer has a personal token; the history records the token's owner, ignoring any name in
  the request. `bhakti.admin.token` still works as one shared token (the name then comes from the page).
  After 10 wrong tokens from one address the API answers 429 for 15 minutes (counted per client
  address in memory, per instance; behind a proxy that address is the proxy's, so also limit at
  the proxy). Tokens are bearer secrets: serve `/admin` over HTTPS only. No user database,
  expiry or revocation beyond changing the environment variable.

## What this is and is not
- Forecasts depend on date and rashi only (computed for Pune as the reference city, like the
  content pipeline); Panchang depends on the chosen city.
- No voice audio and no user accounts. The review token is a single shared secret: put the
  service behind HTTPS and real auth before exposing `/admin`.
