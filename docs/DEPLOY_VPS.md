# Plan: deploy the Spring backend on a VPS and use it in the app

Status: PLAN. Nothing here has been run. Steps marked (repo) need code or files
added to this repository first; I list them as proposed milestones at the end.
Why Spring on a VPS and not Firebase: see `docs/BACKENDS.md` (Firebase is the
recommended beta path; this plan is the alternative, or the staging server).

## Decisions to make first (my defaults in bold)
| Decision | Default | Why |
|---|---|---|
| VPS | **1 vCPU / 2 GB RAM / 25 GB, Ubuntu 24.04 LTS, region near India (Mumbai/Singapore)** | JVM + PostgreSQL fit in 2 GB; 1 GB is too tight |
| Domain | **`api.<yourdomain>` for staging first, then prod** | the app needs HTTPS; release Android blocks cleartext |
| TLS + proxy | **Caddy (automatic Let's Encrypt)** | one small file, renews itself |
| Runtime | **Docker Compose: db + app + caddy** | same image CI builds |
| Content provider | **`template` at first; `anthropic` after the review flow works** | cost and safety: nothing is served unless a reviewer approves it |
| Who reviews | **named reviewers via `REVIEWERS=Name=token`** | history records who approved |

## Phase 0: prerequisites (you)
1. Buy the VPS; add your SSH public key; note the IPv4 address.
2. Buy or pick a domain; create an `A` record `api-staging.<domain>` pointing to the VPS IP. Wait for DNS (check with `dig +short api-staging.<domain>`).
3. (Optional now, needed for AI forecasts) an Anthropic API key. Never put it in the repo or the app.

## Phase 1: harden the server (once)
1. Log in as root, create a deploy user with sudo, disable root and password SSH login.
2. Firewall: allow only 22, 80, 443 (`ufw`). Do NOT open 8787 or 5432.
3. `unattended-upgrades` on; `fail2ban` for SSH; set the timezone to UTC (the app's jobs name `Asia/Kolkata` themselves).
4. Add 2 GB swap (a JVM spike should not kill the box).
5. Install Docker Engine and the compose plugin from Docker's apt repository.

## Phase 2: first deploy (staging)
1. (repo) `docker-compose.prod.yml`: today's `docker-compose.yml` publishes `8787` to the whole internet. For the VPS the app must bind to the internal network only, with Caddy as the one public entry (80/443). Add a `caddy` service and a `Caddyfile`: `api-staging.<domain> { reverse_proxy app:8787 }`.
2. On the VPS: clone the repo, create `/opt/bhakti/.env` (mode 600) with `POSTGRES_PASSWORD`, `REVIEWERS` (12+ char random tokens: `openssl rand -base64 24`), `BHAKTI_PROVIDER=template`. No secrets in git.
3. `docker compose -f docker-compose.prod.yml up -d --build` (first build ~5-10 min; the Docker image has never been built by me, so expect a first-run fix).
4. Verify from your laptop:
   - `curl https://api-staging.<domain>/healthz` -> `{"status":"ok"}`
   - `python3 scripts/check_openapi.py https://api-staging.<domain>` (the repo's contract checker)
   - `BHAKTI_API=https://api-staging.<domain> flutter test test/contract` (opt-in app contract test)

## Phase 3: content must exist or the app shows nothing
The API serves APPROVED content only. In dev mode the template text is auto-approved; with real review it is not.
1. Open `https://api-staging.<domain>/admin`, sign in with a reviewer token.
2. Draft the coming weeks (the nightly drafting job at 01:30 IST does it automatically when `BHAKTI_DRAFTING=true`), review, approve. Decide how far ahead you must stay approved: the app plans 14 days of notifications, so keep at least 14 days approved or users get empty days.
3. Dinvishesh: import and approve per day in the Dinvishesh tab (`BHAKTI_INGEST=true` for the nightly import).
4. The astrologer review (festival list, sample forecasts) happens here. This is a launch blocker, not a technical step.
5. Turn on AI drafting later: `BHAKTI_PROVIDER=anthropic`, `ANTHROPIC_API_KEY`, `BHAKTI_CONTACT`. Reviewers still approve every text.

## Phase 4: backups, monitoring, updates
1. (repo) A nightly cron script on the VPS: `pg_dump` plus `GET /admin/api/export`, kept 14 days, copied OFF the VPS (object storage or your laptop). A backup on the same disk is not a backup. Test a restore once.
2. Uptime monitor on `/healthz` (UptimeRobot or similar, free) with email/phone alert.
3. `docker compose logs` is your log; set Docker log rotation (`max-size: 10m`, `max-file: 3`).
4. Updates: `git pull && docker compose -f docker-compose.prod.yml up -d --build`; take an export first. (repo, optional) a GitHub Actions deploy job over SSH once this works by hand.
5. Rate limit: the admin lockout is per address and sees the proxy's address behind Caddy; add a Caddy rate limit for `/admin/*` and consider restricting `/admin` by IP or VPN.

## Phase 5: use it in the app
1. Put the real URL in `app/config/staging.json` (`API_BASE_URL`: `https://api-staging.<domain>`) and later `prod.json`; also `PRIVACY_POLICY_URL` and `SUPPORT_EMAIL`. These files are committed, so the URL is public (it is not a secret). Firebase keys can stay empty unless you use Firebase telemetry.
2. Build and install on a phone: `flutter build apk --flavor staging --dart-define-from-file=config/staging.json`, or run the existing staging workflow (`cd-staging.yml`) after the Firebase App Distribution secrets exist.
3. Run `docs/DEVICE_TEST.md` against the staging URL (notifications, Marathi voice, offline, background refresh). Nothing in the app has been verified on a real device yet.
4. Optional later: serve voice audio (`BHAKTI_TTS`, Google Cloud TTS key) and test the `audioUrl` path.
5. Production: second domain `api.<domain>`, second `.env` and database (or a separate VPS), `prod.json`, release signing per `docs/RELEASE.md`, then the Play closed test per `docs/BETA.md`.

## Risks to keep in mind
- One VPS is a single point of failure; the app caches days it has fetched, so a short outage costs only new days.
- The admin page uses bearer tokens: HTTPS only, long random tokens, rotate by editing `.env` and restarting.
- The Docker image, compose stack, real Anthropic/Wikipedia/TTS calls and all device behaviour are untested by me.
- Cost: VPS roughly a few USD/month; AI drafting costs per call (check the current price before enabling); domain yearly.

## Proposed milestones (say "go" to start any)
- M38 (repo): `docker-compose.prod.yml` + `Caddyfile` + `.env.example`, `docs` runbook, validated with `docker compose config` and a local Caddy-less smoke test where possible.
- M39 (repo): backup and restore scripts (`pg_dump` + export), cron example, restore test against Postgres.
- M40 (repo): `deploy.yml` GitHub Actions workflow (SSH, pull, up -d, health check, rollback to the previous image on failure).
- M41: staging config and a documented end-to-end run against the real VPS once you have one (needs your server; I cannot create it).
