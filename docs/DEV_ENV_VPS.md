# Dev environment on the VPS (jar + nohup)

Goal: the backend runs in **dev mode** on the VPS so the app always has content, and the admin API
is on so you can try drafting and approving. Checked locally with the real jar (healthz, bundle,
admin 401/200, draft, approve all worked); **not yet run on your VPS**.

## What dev mode does
- `SPRING_PROFILES_ACTIVE=dev` turns on `bhakti.content.auto-approve-templates`: every date gets
  template text served as approved, so the app shows a forecast without any review.
- The admin API (`/admin/api/**`) works as soon as `bhakti.admin.reviewers` (or `bhakti.admin.token`) is set. Without
  a token it answers 503; with a wrong one, 401.
- Panchang, calendar, festivals and Dinvishesh (19 curated items) need no configuration.
- In production you leave the profile **off**; then only items you approve reach the app (see
  `ADMIN_UI_PLAN.md` for the review screen).

## One-time setup
```bash
# on the VPS, as a normal user, Java 17+ installed
mkdir -p ~/bhakti && cd ~/bhakti
# copy these files here: the jar, dev-run.sh, setup-postgres.sh, config/application.properties.example
cp config/application.properties.example config/application.properties && chmod 600 config/application.properties
nano config/application.properties        # set bhakti.admin.reviewers=YourName=<output of: openssl rand -base64 24>
chmod +x dev-run.sh setup-postgres.sh
sudo ./setup-postgres.sh --env config/application.properties   # PostgreSQL user+database "bhakti" on localhost, writes the 3 datasource lines
```
Build the jar on your machine: `cd backend/spring && ./gradlew bootJar` → `build/libs/bhakti-backend-*.jar`,
then `scp` it, `dev-run.sh`, `setup-postgres.sh` and `config/application.properties.example` to the VPS.
`./gradlew bootJar` includes the admin UI (React) from `src/main/resources/static/admin` and fails if it is missing;
to rebuild the UI from source in the same step (needs Node 22+): `./gradlew bootJar -PadminUi=build`.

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
The review app at `$B/admin` (also `/admin/`) does the same with buttons: sign in with your token, then use Dashboard and Review (keys J/K/A/R). Dinvishesh, voice, backup/restore and the activity history are in the same app (tabs at the top).

## Optional switches (edit `config/application.properties`, then `restart`)
| Setting | Effect |
|---|---|
| `bhakti.content.provider=anthropic` + `bhakti.anthropic.api-key=...` | Claude writes the drafts (type the key into the file on the server, never in chat) |
| `bhakti.content.drafting.enabled=true` | Nightly 01:30 IST job drafts the next 7 days and 2 weeks |
| `bhakti.content.ingest.enabled=true` + `bhakti.wikimedia.contact=you@example.org` | Nightly Wikipedia Dinvishesh candidates (pending until approved) |
| `spring.datasource.url=jdbc:h2:file:./data/bhakti;MODE=PostgreSQL` | H2 file instead of PostgreSQL (quick tests only) |

Note: the nightly jobs run inside the process, so they only run while the jar is up. After a VPS
reboot, `nohup` does not restart it; run `./dev-run.sh start` again (or later use `bhakti.service`).

## Database: PostgreSQL on the same VPS
`setup-postgres.sh` (run with `sudo`) installs PostgreSQL if it is missing, creates the user **bhakti** and the
database **bhakti**, checks the password login over `localhost`, and writes `spring.datasource.url`,
`spring.datasource.username` and `spring.datasource.password` into `config/application.properties` (a `.bak` copy is kept).
It never drops anything, so it is safe to run again; it warns if PostgreSQL listens on more than localhost.
The tables are created by the app itself on first start (Flyway). Then `./dev-run.sh restart`.

**Moving what you already approved from H2:** before switching, open `/admin` -> Tools -> *Download backup*.
After the restart on PostgreSQL, Tools -> *Restore* (the same file). Existing rows are kept, so a repeat is harmless.
Checked locally against PostgreSQL 16: schema created, a forecast approved on H2 was imported and then served.

## Backups
PostgreSQL: `pg_dump` as the `postgres` user (the nightly `deploy/backup.sh` does it for the systemd setup), or
`GET /admin/api/export` (JSON of all forecasts and Dinvishesh) from the admin page. With H2 the data lives in
`./data` next to the jar: copy it while the app is stopped.

## Before going to production
Remove `SPRING_PROFILES_ACTIVE=dev` (PostgreSQL is already the default here), run under `deploy/bhakti.service`, and
approve content for real. Then the app shows "no forecast yet" for any day nobody approved.
