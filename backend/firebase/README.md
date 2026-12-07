# Firebase backend

```
app ──HTTPS──> Hosting (/v1/** rewrite, CDN cache) ──> Cloud Function `api` (asia-south1)
                                                          │ Panchang computed in code
                                                          └─ Firestore: forecasts, dinvishesh
Cloud Scheduler ─> `draftForecasts` (01:30 IST, Claude drafts, needs ANTHROPIC_API_KEY)
               └─> `ingestDinvishesh` (02:00 IST, Wikipedia candidates, pending)
You (local) ─> `npm run review` ─> approve drafts/items in Firestore
```

Only **approved** forecasts and Dinvishesh items are served. Drafts and
pending items are invisible to the app. Firestore rules deny all client
access; only functions and your review tool (Admin SDK) touch the data.

Shared logic (`backend/api`, `panchang`, `content`, `dinvishesh`) is copied
into `functions/shared` by `npm run sync` (also run automatically before test
and deploy); that folder is generated and git-ignored.

**Fast path:** after steps 1–4 below, run `backend/firebase/deploy-staging.sh <project-id>` (tests, secret, deploy, smoke test).

## One-time setup (needs your Google account; nothing here exists yet)
1. Create Firebase projects (staging, prod). Upgrade to the **Blaze** plan
   (Functions, Scheduler and Secret Manager require it; the free quota is
   large and a daily 12-call job costs very little).
2. Create Firestore in **asia-south1** (the location cannot be changed later).
3. `cp .firebaserc.example .firebaserc` and put your project ids in.
4. Secrets/params:
   ```bash
   firebase functions:secrets:set ANTHROPIC_API_KEY --project <staging>
   ```
   and set `WIKIMEDIA_CONTACT` (a URL or email, used in the Wikimedia
   User-Agent) when `firebase deploy` prompts for it.
5. Deploy: `firebase deploy --only functions,firestore,hosting --project <staging>`.
6. Put `https://<project>.web.app` in `app/config/staging.json` (and prod).
7. Load the repo-reviewed curated Dinvishesh items once:
   `cd functions && GOOGLE_CLOUD_PROJECT=<id> npm run seed-curated`
   (uses `gcloud auth application-default login`).
8. Review content: `GOOGLE_CLOUD_PROJECT=<id> REVIEW_TOKEN=<12+ chars> npm run review`,
   open http://127.0.0.1:8788 and `/dinvishesh`. Nothing is public until approved.
9. CI deploy (optional): repo secret `FIREBASE_SERVICE_ACCOUNT_JSON`, repo
   variable `FIREBASE_STAGING_PROJECT`.

## Local
`cd functions && npm ci && npm test` runs everything against an in-memory
Firestore fake. With firebase-tools and Java you can also run
`firebase emulators:start` and `FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 GOOGLE_CLOUD_PROJECT=demo-bhakti npm run seed-dev`
(the seed refuses to run without the emulator variable).

## Not verified yet
Deploy, the emulator, the Firestore rules and the scheduled jobs have not been
run against real Firebase (no account or emulator in the build container).
The first deploy is the real test; check `firebase functions:log`.
Costs to watch: Claude calls (12 per night), Cloud Functions, Firestore reads
(Hosting's CDN cache absorbs most API traffic).
