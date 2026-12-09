# Architecture

```
Phone app (Flutter, Marathi + English)
   │ HTTPS  (API_BASE_URL in app/config/*.json)
   ▼
Caddy ─► Spring Boot jar (Java 17, backend/spring)
          ├─ Panchang + calendar: computed in code (Astro.java, Panchang.java, data/locations.json)
          ├─ Database: H2 file (dev) or PostgreSQL (SPRING_DATASOURCE_*)
          ├─ Forecasts (daily/weekly) and Dinvishesh: stored, served only when APPROVED
          ├─ Voice: Google TTS (optional) + on-device TTS fallback
          ├─ /admin review page (bhakti.admin.token)
          └─ Jobs (off by default): nightly drafting (bhakti.content.drafting.enabled), Wikipedia import (bhakti.content.ingest.enabled)
```

`backend/firebase` is an alternative host for the same API (Cloud Functions + Firestore). Use one backend, not both.

## Where things come from
| Data | Source | Configure |
|---|---|---|
| Panchang, calendar, festivals | Computed by the backend | Nothing; astrologer review before launch |
| Rashi forecasts | Templates, or Claude (`bhakti.content.provider=anthropic`, `bhakti.anthropic.api-key`) | Approve drafts at `/admin` |
| Dinvishesh | Curated JSON + Wikipedia import | `bhakti.content.ingest.enabled`, `bhakti.wikimedia.contact`; approve at `/admin` |
| Voice | Phone TTS; optional Google TTS | Google key (optional) |
| Analytics/crashes | Firebase, only with user consent | `FIREBASE_*` in app config (empty = off) |

## On the phone
Riverpod state, go_router, dio, cache-first day bundles, local notifications (exact-time, full-screen with voice when allowed), workmanager background refresh, home-screen widget.

Dev profile auto-approves template forecasts; production does not, so an unapproved day shows "no forecast yet".

See `DEPLOY_VPS.md`, `BACKENDS.md`, `LAUNCH.md`.
