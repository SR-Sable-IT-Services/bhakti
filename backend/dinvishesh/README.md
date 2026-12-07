# Dinvishesh (दिनविशेष) - "this day" content

Two sources, both human-approved before they reach the app:

| Source | How | Approval |
|---|---|---|
| `curated.json` | Marathi/English items written by hand (Maharashtra Day, Shivaji Jayanti, Ambedkar, Phule, Tilak ...) | Reviewed in the repository (pull request); loaded as approved by `seed-curated.mjs` |
| Marathi Wikipedia | `ingest.mjs` reads the "<month> <day>" page (e.g. "डिसेंबर ८") and stores each bullet as a **pending** candidate | A reviewer approves, edits or rejects each item in the review UI |

Wikipedia text is CC BY-SA 4.0. Every Wikipedia item keeps its source name, page URL and
revision id; the API passes the source name to the app, which shows "Source: Marathi Wikipedia
(CC BY-SA 4.0)". Re-ingesting never duplicates an item or changes a review decision.

## Commands

```bash
cd backend/dinvishesh
node seed-curated.mjs                                   # load curated items (idempotent)
BHAKTI_CONTACT=<email-or-url> node ingest.mjs --day 12-08          # one day
BHAKTI_CONTACT=<email-or-url> node ingest.mjs --day all            # whole year, 3 s between pages
REVIEW_TOKEN=<secret> node ../content/review-server.mjs            # then open /dinvishesh
```

- `BHAKTI_CONTACT` goes into the User-Agent as Wikimedia requires. Wikimedia rate-limits anonymous
  clients (HTTP 429); the fetcher honours `Retry-After` and backs off, and `--day all` is paced.
- Candidates are sorted by a relevance hint (India / Maharashtra words) in the review UI. The
  pages are mostly world trivia, so expect to reject most of them.
- Only items with `status: approved` and text in the user's language are served, at most 5 per day,
  festivals first, then events, births, deaths (newest year first).

## Known gaps
- English text exists only for curated items; ingested Wikipedia items are Marathi-only, so English
  users see just the curated ones until an English source or translation step is added.
- Tithi-based observances (Shivrajyabhishek Din, Mahashivratri etc.) belong to the Panchang
  specials, not here, because they move on the Gregorian calendar.
