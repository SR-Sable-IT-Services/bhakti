# Two backends: which one to run

The repository has two implementations of the same API (`docs/api/openapi.yaml`). They give identical
Panchang, calendar and bundle output (the Spring one is golden-tested against the Node one) and the
app does not care which it talks to.

| | Firebase (Node) `backend/firebase` | Spring Boot (Java 17) `backend/spring` |
|---|---|---|
| Hosting | Cloud Functions + Hosting CDN + Firestore (asia-south1) | any JVM host / container; PostgreSQL (or H2 for dev) |
| Scheduled drafting (Claude) | yes, 01:30 IST daily, weekly 01:45 | yes, 01:30 IST (`bhakti.content.drafting.enabled=true`), same prompts and schema |
| Wikipedia Dinvishesh ingest | yes, 02:00 IST | yes, 02:00 IST (`bhakti.content.ingest.enabled=true`) and on demand |
| Review tool | local CLI/web (`npm run review`), shared token | `/admin` web page: Status, Forecasts, Dinvishesh, Backup; per-reviewer tokens |
| Server voice (Cloud TTS) | yes (`renderVoice`) | yes (render endpoint, file store) |
| Backup/restore of review state | Firestore export | JSON export/restore in `/admin` |
| Caching | Hosting CDN | ETag + `Cache-Control: public, max-age=300` (put a CDN in front) |
| Health check | Functions platform | `GET /healthz` (checks the database) |
| Cost/ops | serverless, scales to zero, nothing to patch | you run and patch a service and a database |

## What has actually been run
- **Both:** Panchang, calendar and bundle output agree (820 Panchang days, 49 API responses, 48 voice
  scripts); responses conform to the OpenAPI file (`scripts/check_openapi.py`); the app's parsers
  accept both (`app/test/contract`).
- **Node:** unit tests pass (panchang 15, content 16, dinvishesh 15, mock 11, firebase functions 16).
  **Never deployed**, but on the Firebase emulators (M30) the `api` function behind the Hosting
  rewrite served 918 spec-conformant documents and passed the smoke test, the Firestore rules denied
  client reads and writes, and the review tool approved a draft that then appeared in the API (other
  rashis stayed hidden). That run found and fixed a bug that would have blocked `firebase deploy`
  (root README, M30). The job functions, Firestore stores, Storage uploader and Storage rules were also run against the emulators (M31, with stubbed Claude, Wikipedia and Text-to-Speech). Still untested: Scheduler, Secret Manager, the real Hosting CDN, and the live external calls.
- **Spring:** its test suite passes on H2 and the service ran on a real PostgreSQL 16 (draft, approve,
  restart-safe). **Docker image and compose file never built.** The admin page was driven in headless
  Chromium.
- **Neither:** the live Anthropic, Wikipedia and Cloud Text-to-Speech calls; any traffic from a real
  phone.

## Recommendation
Start on **Firebase** for the beta: no server to run, a CDN in front, the scheduled jobs and the
review tool already exist, and the cost is small. Keep **Spring** as the dev server (what
`dist/` APK builds point at) and as the option if you later want a conventional service, a relational
database, or a review UI for several reviewers with their own tokens. Do not run both against the same
reviewers: content approved in one is not in the other (the Spring export/import is a Spring-only
format).

If you pick Spring for production, first: build and run the Docker image, put HTTPS and a CDN in front
of it, move `/admin` behind real authentication, and back up the database.
