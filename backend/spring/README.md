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
| Review workflow | no profile, `REVIEW_TOKEN` set | nothing public until a reviewer approves |

- **Database:** H2 file `./data/bhakti` by default. For PostgreSQL set
  `SPRING_DATASOURCE_URL=jdbc:postgresql://host/db`, `SPRING_DATASOURCE_USERNAME`,
  `SPRING_DATASOURCE_PASSWORD`. The migration uses portable SQL, but **only H2 has been run**.
- **Review page:** open `/admin`, enter the `REVIEW_TOKEN` (12+ characters; with no token the
  review API answers 503 and stays off) and your name. Pick a day or a week (its Monday),
  *Draft this period*, then edit / approve / reject each rashi. Validation (banned phrases,
  length, script, lucky number) blocks approval until fixed; any edit returns the entry to draft.
  The Dinvishesh tab approves or rejects pending items.
- **API** (Bearer token): `GET /admin/api/entries?period=day|week&key=YYYY-MM-DD`,
  `GET /admin/api/entries/pending`, `PUT|POST .../entries/{period}/{key}/{rashi}[/approve|/reject]`,
  `POST /admin/api/draft {period,key,force}`, `GET /admin/api/dinvishesh?status=pending`,
  `POST /admin/api/dinvishesh/{id}/approve|reject`.
- **Nightly drafting:** `bhakti.content.drafting.enabled=true` drafts the next 7 days and 2
  weeks at 01:30 IST as DRAFT, never overwriting existing entries. The text is the
  **template wording**; an AI provider (the Node `anthropic` one) has not been ported.
- Curated Dinvishesh is loaded as approved at startup (git review is its approval).
  Wikipedia importers have not been ported; `DinviseshService.addPending` is the hook.

## What this is and is not
- Forecasts depend on date and rashi only (computed for Pune as the reference city, like the
  content pipeline); Panchang depends on the chosen city.
- No voice audio and no user accounts. The review token is a single shared secret: put the
  service behind HTTPS and real auth before exposing `/admin`.
