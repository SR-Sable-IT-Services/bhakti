# Firebase backend

> **Status: not in use.** The production and dev backend is `backend/spring` on the VPS. This Firebase
> version is kept as a tested alternative (see `docs/BACKENDS.md`); use one backend, not both. Its deploy
> workflow (`.github/workflows/deploy-backend.yml`) does nothing unless the `FIREBASE_SERVICE_ACCOUNT_JSON`
> secret and `FIREBASE_STAGING_PROJECT` variable are set, so a warning in that workflow is expected.
> To retire it, delete `backend/firebase`, that workflow, and the Firebase job in `backend-ci.yml`.

```
app ──HTTPS──> Hosting (/v1/** rewrite, CDN cache) ──> Cloud Function `api` (asia-south1)
                                                          │ Panchang computed in code
                                                          └─ Firestore: forecasts, dinvishesh
Cloud Scheduler ─> `draftForecasts` (01:30 IST, Claude drafts, needs ANTHROPIC_API_KEY)
               ├─> `draftWeekly` (01:45 IST, weekly outlooks for the next two weeks, drafts)
               └─> `ingestDinvishesh` (02:00 IST, Marathi + English Wikipedia candidates, pending)
You (local) ─> `npm run review` ─> approve drafts/items in Firestore
```

Only **approved** forecasts and Dinvishesh items are served. Drafts and
pending items are invisible to the app. Firestore rules deny all client
access; only functions and your review tool (Admin SDK) touch the data.

Shared logic (`backend/api`, `panchang`, `content`, `dinvishesh`) is copied
into `functions/shared` by `npm run sync` (also run automatically before test
and deploy); that folder is generated and git-ignored.

**Fast path:** after steps 1–4 below, run `backend/firebase/deploy-staging.sh <project-id>` (tests, secret, deploy, smoke test).

## Try it locally on the emulators (no Google account)
Verified in M30: the real `api` function through the Hosting rewrite, Firestore rules, and the
review tool, on the Firebase emulators. Needs `firebase-tools` and Java 21 or newer.
```bash
cd backend/firebase/functions && npm ci
echo "WIKIMEDIA_CONTACT=you@example.org" > .env.local   # params the emulator asks for
echo "ANTHROPIC_API_KEY=dummy" > .secret.local           # not used unless a draft job runs
cd .. && firebase emulators:start --only functions,firestore,hosting --project demo-bhakti
# in another shell:
cd functions && export FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 GOOGLE_CLOUD_PROJECT=demo-bhakti
npm run seed-curated && npm run seed-dev
python3 ../../../scripts/check_openapi.py http://127.0.0.1:5000     # API matches the spec
node scripts/smoke.mjs http://127.0.0.1:5000
```
(`.env.local` and `.secret.local` are for local use only; do not commit them.) The emulator does not
trigger the scheduled functions (they need the Pub/Sub emulator), so their logic is tested directly:

```bash
cd backend/firebase && firebase emulators:exec --only firestore,storage --project demo-bhakti \
  "cd functions && npm run test:emulator --silent"
```
`functions/test-emulator/emulator.mjs` runs the real job functions, Firestore stores, Storage uploader
and API handler against the emulators with stubbed Claude, Wikipedia and Text-to-Speech (8 steps:
drafts hidden until approved, per-rashi approval, pending Dinvishesh, audio in Storage linked from the
bundle, and the Storage rules). Still untested: the live Claude, Wikipedia and Text-to-Speech calls, and
the Scheduler/Secret Manager wiring.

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
   open http://127.0.0.1:8788 (daily), `/?kind=weekly` (weekly, pick a Monday) and
   `/dinvishesh`. Nothing is public until approved. English Dinvishesh items need
   `en.wikipedia.org` reachable from the function (default Cloud Functions egress is open).
9. CI deploy (optional): repo secret `FIREBASE_SERVICE_ACCOUNT_JSON`, repo
   variable `FIREBASE_STAGING_PROJECT`.

## Voice audio (optional, off by default)
The app always has the on-device voice. If you turn server audio on, the API
adds `voice.audioUrl` to a day's bundle and the app plays it (falling back to
the device voice if it cannot). Audio is Marathi or English according to the
user's language, rendered nightly (03:00 IST) for approved days only, shared
between cities with identical text, and never contains the user's name.
1. Enable the Cloud Text-to-Speech API in the Google Cloud project, and
   Firebase Storage (`firebase deploy --only storage` is part of the normal deploy).
2. Set `VOICE_AUDIO=on` (and optionally `VOICE_NAME_MR`, `VOICE_NAME_EN`; defaults
   `mr-IN-Wavenet-A` / `en-IN-Wavenet-A`, check they exist in your project's
   voice list) in `functions/.env.<project>`, then deploy.
3. Cost: roughly 12 rashis x 2 languages x ~600 characters per day per distinct
   text; one run is capped at 300 new files. Wavenet has a monthly free
   allowance, then per-character pricing; check current Google pricing.
Turn it off any time with `VOICE_AUDIO=off`; the app silently uses the device voice.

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
