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

## What this is and is not
- Forecast text is the **template wording**, not reviewed or AI-written content;
  every date is served as if approved. It is for development and demos only.
- No database, no review workflow, no voice audio. Those live in
  `backend/firebase` (production path). A production Spring deployment would add
  a content store and the review step first.
- Forecasts depend on date and rashi only (computed for Pune as the reference
  city, like the content pipeline); Panchang depends on the chosen city.
