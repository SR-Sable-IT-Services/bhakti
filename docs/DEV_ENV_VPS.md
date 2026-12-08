# Dev environment on the VPS (jar + nohup)

Goal: the backend runs in **dev mode** on the VPS so the app always has content, and the admin API
is on so you can try drafting and approving. Checked locally with the real jar (healthz, bundle,
admin 401/200, draft, approve all worked); **not yet run on your VPS**.

## What dev mode does
- `SPRING_PROFILES_ACTIVE=dev` turns on `bhakti.content.auto-approve-templates`: every date gets
  template text served as approved, so the app shows a forecast without any review.
- The admin API (`/admin/api/**`) works as soon as `REVIEWERS` (or `REVIEW_TOKEN`) is set. Without
  a token it answers 503; with a wrong one, 401.
- Panchang, calendar, festivals and Dinvishesh (19 curated items) need no configuration.
- In production you leave the profile **off**; then only items you approve reach the app (see
  `ADMIN_UI_PLAN.md` for the review screen).

## One-time setup
```bash
# on the VPS, as a normal user, Java 17+ installed
mkdir -p ~/bhakti && cd ~/bhakti
# copy these three files here: the jar, dev-run.sh, bhakti-dev.env.example
cp bhakti-dev.env.example bhakti-dev.env && chmod 600 bhakti-dev.env
nano bhakti-dev.env        # set REVIEWERS=YourName=<output of: openssl rand -base64 24>
chmod +x dev-run.sh
```
Build the jar on your machine: `cd backend/spring && ./gradlew bootJar` → `build/libs/bhakti-backend-*.jar`,
then `scp` it, `dev-run.sh` and `bhakti-dev.env.example` to the VPS.

## Run
```bash
./dev-run.sh start         # nohup java -jar ..., waits for /healthz
./dev-run.sh check YOUR_TOKEN
./dev-run.sh logs          # Ctrl-C to leave the log
./dev-run.sh restart       # after uploading a new jar
./dev-run.sh stop
```
`check` should print `healthz: 200`, a bundle with `panchang, rashi_prediction, rashi_weekly`,
`admin w/o token: 401` and `admin with token: 200`.

## Reach it from the internet
The app uses `https://products.quantum-stack.com`. Caddy (or nginx) must proxy 443 to
`127.0.0.1:8787`. Use `deploy/Caddyfile` as the base. Keep ports 8787 and 5432 closed in the firewall.
From your laptop run `deploy/verify.sh https://products.quantum-stack.com YOUR_TOKEN`.

## Try the review flow (still in dev)
```bash
T="Authorization: Bearer YOUR_TOKEN"; B=https://products.quantum-stack.com
curl -H "$T" $B/admin/api/status                       # coverage of the next 7 days
curl -H "$T" -H 'content-type: application/json' -X POST $B/admin/api/draft \
     -d '{"period":"day","key":"2026-12-09"}'          # draft one day for all 12 rashis
curl -H "$T" $B/admin/api/entries/pending              # list drafts
curl -H "$T" -H 'content-type: application/json' -X POST \
     $B/admin/api/entries/day/2026-12-09/mesha/approve -d '{}'
```
The review app at `$B/admin` (also `/admin/`) does the same with buttons: sign in with your token, then use Dashboard and Review (keys J/K/A/R). The old page with Dinvishesh, voice and export/import is at `$B/admin/legacy.html` until those move into the new app.

## Optional switches (edit `bhakti-dev.env`, then `restart`)
| Setting | Effect |
|---|---|
| `BHAKTI_PROVIDER=anthropic` + `ANTHROPIC_API_KEY=...` | Claude writes the drafts (type the key into the file on the server, never in chat) |
| `BHAKTI_DRAFTING=true` | Nightly 01:30 IST job drafts the next 7 days and 2 weeks |
| `BHAKTI_INGEST=true` + `BHAKTI_CONTACT=you@example.org` | Nightly Wikipedia Dinvishesh candidates (pending until approved) |
| `SPRING_DATASOURCE_URL=jdbc:postgresql://...` | PostgreSQL instead of the H2 file (add `_USERNAME`, `_PASSWORD`) |

Note: the nightly jobs run inside the process, so they only run while the jar is up. After a VPS
reboot, `nohup` does not restart it; run `./dev-run.sh start` again (or later use `bhakti.service`).

## Backups
H2 data lives in `./data` next to the jar. Copy it while the app is stopped, or use
`GET /admin/api/export` (JSON of all forecasts and Dinvishesh) from the admin page.

## Before going to production
Remove `SPRING_PROFILES_ACTIVE=dev`, switch to PostgreSQL, run under `deploy/bhakti.service`, and
approve content for real. Then the app shows "no forecast yet" for any day nobody approved.
