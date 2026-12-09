# Plan: deploy the Spring backend on a VPS (plain bootJar, no Docker) and use it in the app

Status: PLAN. Nothing here has been run on a VPS. Steps marked (repo) need files
added to this repository first (see the milestones at the end).
Why Spring on a VPS and not Firebase: see `docs/BACKENDS.md` (Firebase is the
recommended beta path; this is the alternative, or the staging server).

No Docker means: Java 17 + PostgreSQL 16 + Caddy installed from apt, the app run
as a systemd service from one jar. This path is the better tested one: the jar
was run against a real PostgreSQL 16 (draft, approve, jar run) in an earlier
milestone; the Docker image never was.

## Decisions to make first (my defaults in bold)
| Decision | Default | Why |
|---|---|---|
| VPS | **1 vCPU / 2 GB RAM / 25 GB, Ubuntu 24.04 LTS, near India (Mumbai/Singapore)** | JVM + PostgreSQL fit in 2 GB; 1 GB is too tight |
| Domain | **`api-staging.<domain>` first, `api.<domain>` for prod** | release Android blocks cleartext, so HTTPS is required |
| TLS + proxy | **Caddy from apt (automatic Let's Encrypt)** | one small file, renews itself |
| Database | **PostgreSQL 16 on the same VPS** (H2 file DB only for a throwaway test) | Flyway migrations are tested on both |
| Where to build the jar | **in CI or on your laptop, copy it to the VPS** | Gradle on a 2 GB box is slow and can run out of memory |
| Content provider | **`template` at first; `anthropic` after the review flow works** | nothing is served unless a reviewer approves it |
| Reviewers | **named, `bhakti.admin.reviewers=Name=token,...`** | history records who approved |

## Phase 0: prerequisites (you)
1. Buy the VPS; add your SSH public key; note the IPv4 address.
2. Pick a domain; create an `A` record `api-staging.<domain>` -> VPS IP. Check with `dig +short api-staging.<domain>`.
3. (Optional now) an Anthropic API key for AI drafts. Never in the repo or the app.

## Phase 1: harden the server (once)
1. As root: create a `deploy` user with sudo; disable root login and password SSH.
2. `ufw`: allow only 22, 80, 443. Never open 8787 or 5432.
3. `unattended-upgrades` on, `fail2ban` for SSH, 2 GB swap.
4. Install packages: `openjdk-17-jre-headless postgresql caddy` (Caddy from its official apt repo).
5. Create a system user for the app: `useradd --system --home /opt/bhakti --shell /usr/sbin/nologin bhakti`.

## Phase 2: database
1. `sudo -u postgres createuser bhakti --pwprompt` and `createdb -O bhakti bhakti`.
2. PostgreSQL listens on localhost only (the Ubuntu default). Keep it that way.
3. Flyway creates the tables on first start; no manual SQL.

## Phase 3: build and install the jar
1. Build: `cd backend/spring && ./gradlew bootJar` (Java 17). The jar is `build/libs/*.jar` (the one without `-plain`).
2. Copy: `scp build/libs/<jar> deploy@<vps>:/tmp/` then `sudo install -o bhakti -m 640 /tmp/<jar> /opt/bhakti/bhakti.jar`. Keep the previous jar as `bhakti.jar.prev` for rollback.
3. `/opt/bhakti/config/application.properties` (mode 640, owner root:bhakti; Spring loads it from the working directory, no environment variables). Properties:
   ```
   spring.datasource.url=jdbc:postgresql://localhost:5432/bhakti
   spring.datasource.username=bhakti
   spring.datasource.password=<random>
   bhakti.admin.reviewers=Asha=<12+ char random>,Ravi=<12+ char random>   # openssl rand -base64 24
   bhakti.content.provider=template
   bhakti.content.drafting.enabled=true
   # server.address=127.0.0.1 and server.port=8787 are already the defaults; the proxy is the only way in
   ```
   Later: `bhakti.content.provider=anthropic`, `bhakti.anthropic.api-key`, `bhakti.wikimedia.contact`, `bhakti.content.ingest.enabled=true`.
4. `/etc/systemd/system/bhakti.service`: `User=bhakti`, `WorkingDirectory=/opt/bhakti`, `ExecStart=/usr/bin/java -Xmx768m -jar /opt/bhakti/bhakti.jar`, `Restart=on-failure`, `After=postgresql.service`, hardening (`NoNewPrivileges=true`, `ProtectSystem=full`). `systemctl enable --now bhakti`. Logs: `journalctl -u bhakti -f`.
5. Check locally on the VPS: `curl localhost:8787/healthz` -> `{"status":"ok"}`. Spring shuts down gracefully on stop (`server.shutdown=graceful`).

## Phase 4: HTTPS with Caddy
`/etc/caddy/Caddyfile`:
```
api-staging.<domain> {
    reverse_proxy 127.0.0.1:8787
}
```
`systemctl reload caddy`. Then, from your laptop:
- `curl https://api-staging.<domain>/healthz`
- `python3 scripts/check_openapi.py https://api-staging.<domain>` (repo contract checker)
- `BHAKTI_API=https://api-staging.<domain> flutter test test/contract` (opt-in app contract test)

Add a Caddy rate limit or an IP allowlist for `/admin/*`: the app's own lockout counts the proxy's address, not the client's.

## Phase 5: content must exist or the app shows nothing
The API serves APPROVED content only (the dev profile auto-approves; this setup does not).
1. Open `https://api-staging.<domain>/admin`, sign in with a reviewer token.
2. Draft and approve forecasts. The nightly drafting job (01:30 IST) drafts ahead; reviewers approve. The app plans 14 days of notifications, so keep at least 14 days approved.
3. Dinvishesh: import and approve in its tab (`bhakti.content.ingest.enabled=true` for the nightly import).
4. The astrologer review (festival list, sample forecasts) is a launch blocker, not a technical step.
5. Switch to AI drafts later; reviewers still approve every text.

## Phase 6: backups, monitoring, updates
1. (repo) Nightly cron as `deploy`: `pg_dump bhakti | gzip` plus `GET /admin/api/export`; keep 14 days; copy OFF the VPS (object storage or your laptop). Test a restore once on a scratch database.
2. Uptime monitor on `/healthz` (free service) with alerts.
3. Update routine: take an export; copy the new jar; `cp bhakti.jar bhakti.jar.prev`; `systemctl restart bhakti`; check `/healthz`; if bad, restore `.prev` and restart. (repo, optional) a GitHub Actions deploy job over SSH once this works by hand.
4. Java security updates come with `unattended-upgrades`; restart the service after a JRE update.

## Phase 7: use it in the app
1. Put the real URL in `app/config/staging.json` (`API_BASE_URL`: `https://api-staging.<domain>`), later `prod.json`; also `PRIVACY_POLICY_URL` and `SUPPORT_EMAIL`. These files are committed, so the URL is public (not a secret).
2. Build: `flutter build apk --flavor staging --dart-define-from-file=config/staging.json`, or the existing `cd-staging.yml` once the Firebase App Distribution secrets exist.
3. Run `docs/DEVICE_TEST.md` against that URL on a real phone (nothing in the app has been verified on a device yet).
4. Optional later: server voice audio via Google Cloud TTS and the `audioUrl` path.
5. Production: `api.<domain>`, separate `/opt/bhakti/config/application.properties` and database (or a second VPS), `prod.json`, release signing per `docs/RELEASE.md`, then the Play closed test per `docs/BETA.md`.

## Risks
- One VPS is a single point of failure; the app caches days it already fetched, so a short outage costs only new days.
- Admin uses bearer tokens: HTTPS only, long random tokens, rotate by editing `/opt/bhakti/config/application.properties` and restarting.
- Untested by me: everything on a real VPS, the live Anthropic/Wikipedia/TTS calls, all device behaviour.
- Cost: VPS a few USD/month; AI drafting is per call (check current price before enabling); domain yearly.

## Proposed milestones (say "go" to start any)
- M38 (done): `backend/spring/deploy/` (install.sh, systemd unit, Caddyfile, env example, README); see its README for what was and was not tested.
- M39 (done): `deploy/backup.sh`, `restore.sh`, systemd timer; restore tested on local PostgreSQL (see deploy/README.md).
- M40 (done): `deploy/update.sh` (backup, restart, health check, rollback) and `.github/workflows/deploy-vps.yml` (manual); see deploy/README.md.
- M41 (prepared, NOT run): `deploy/FIRST_RUN.md` checklist and `deploy/verify.sh`. The run itself needs your server and domain; I cannot create one.
