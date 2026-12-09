# Deploy files (plain jar, no Docker)

Plan and rationale: `docs/DEPLOY_VPS.md`.

| File | Goes to | Purpose |
|---|---|---|
| `setup-postgres.sh` | run as root, any time | PostgreSQL on localhost with user + database `bhakti` (safe to rerun); can write the datasource lines into an env file. For the `dev-run.sh` setup; `install.sh` does this itself |
| `install.sh` | run once, as root | packages, `bhakti` user, PostgreSQL role+db, secrets, jar, systemd, Caddy, firewall, health check |
| `bhakti.service` | `/etc/systemd/system/` | runs `/opt/bhakti/bhakti.jar` with `/opt/bhakti/config/application.properties` |
| `config/application.properties.example` | `/opt/bhakti/config/application.properties` (600) | settings; `install.sh` fills in random passwords/tokens |
| `backup.sh`, `restore.sh` | `/opt/bhakti/` | nightly `pg_dump` + app export; restore from a dump |
| `bhakti-backup.service/.timer` | `/etc/systemd/system/` | runs the backup at 03:15 IST |
| `update.sh` | `/opt/bhakti/` | install a new jar: backup, restart, health check, automatic rollback |
| `verify.sh` | run from your laptop | checks a deployed URL: health, TLS, redirect, caching headers, admin auth, closed ports, OpenAPI contract, approved content |
| `Caddyfile` | `/etc/caddy/Caddyfile` | HTTPS for your domain, proxy to 127.0.0.1:8787 |

```bash
cd backend/spring && ./gradlew bootJar          # on your laptop or CI (Java 17)
scp -r deploy build/libs/bhakti-backend-0.1.0.jar you@vps:~/
ssh you@vps 'cd ~ && sudo DOMAIN=api-staging.example.org JAR=./bhakti-backend-0.1.0.jar ./deploy/install.sh'
```

Re-running `install.sh` with a new jar updates it and keeps the previous one as `bhakti.jar.prev`
(rollback: copy it back over `bhakti.jar`, `systemctl restart bhakti`). It never overwrites
`/opt/bhakti/config/application.properties` or the database password.

## What was checked, and what was not
Checked here (Java 21 container, PostgreSQL 16): `bash -n` and `shellcheck` on the script;
`systemd-analyze verify` on the unit (with the user/jar paths swapped for ones that exist here);
the SQL that creates the role and database; the real jar started from the generated env file against
that PostgreSQL (Flyway ran, `/healthz` 200, `/admin/api/status` 401 without a token and 200 with a
reviewer token, public API 200); the app listens on loopback only by default (`server.address=127.0.0.1`).

**Not run:** `install.sh` itself end to end (apt, Caddy's repository, `ufw`, `systemctl` need a real
Ubuntu VPS), the unit under real systemd with the `bhakti` user and hardening options, Caddy and
Let's Encrypt, and anything on Java 17 (the container has 21; the build targets 17 and CI uses 17).
Expect to fix small things on the first real run; ufw enabling over SSH is the one to watch (the script
allows 22 first).

## Backups (M39)
`backup.sh` writes `/var/backups/bhakti/bhakti-<utc>.sql.gz` (pg_dump with `--clean --if-exists
--no-owner`, so the app's own database role can restore it) and `bhakti-<utc>.export.json` (the app's
review-state export, a second copy that does not depend on PostgreSQL). Files older than `KEEP_DAYS`
(14) are deleted. If the app is down the export is skipped with a warning and the dump still succeeds.
Set `OFFSITE=user@host:/path/` (rsync over SSH, add it as `Environment=` in the service) to copy off
the server; **a backup that stays on the same disk is not a backup**, and no off-site target is
configured or tested here.

Restore: `sudo /opt/bhakti/restore.sh /var/backups/bhakti/<file>.sql.gz --yes`. It checks the gzip,
stops the service, applies the dump in ONE transaction (a bad dump changes nothing), starts the
service and waits for `/healthz`. Run a rehearsal on a scratch database before you need it.

Tested here against PostgreSQL 16 and the real jar: drafted 12 entries and approved one, backed up,
rejected it and approved another, stopped the app, restored, and the entries matched the backup
exactly; refusal without `--yes`; a truncated gzip refused; a dump with an SQL error left the data
unchanged; retention deleted a 30-day-old file and kept others. **Not run:** the systemd timer, the
`systemctl` stop/start path in `restore.sh`, the rsync off-site copy, and `install.sh` end to end.

## Updating, by hand or from GitHub Actions (M40)
`update.sh <new.jar>` (as root): checks the file is a bootable jar, takes a backup and refuses to
continue if the backup fails, keeps the old jar as `bhakti.jar.prev`, restarts, waits for `/healthz`
(90 s), and if the new version is unhealthy puts the old jar back and restarts it (exit 1). Flyway
migrations only go forward: if a new version migrated the schema and then failed, the rolled-back jar
may not match the schema; restore the pre-update dump with `restore.sh`.

Manual: `scp build/libs/<jar> you@vps:/tmp/bhakti-new.jar && ssh you@vps sudo /opt/bhakti/update.sh /tmp/bhakti-new.jar`

GitHub Actions: workflow `Deploy backend to VPS` (`.github/workflows/deploy-vps.yml`), manual
(workflow_dispatch), choose `staging` or `production`. One-time setup:
1. On the VPS, re-run `install.sh` with `DEPLOY_USER=deploy` (installs `update.sh` and a sudo rule that
   allows that user to run only `/opt/bhakti/update.sh /tmp/bhakti-new.jar` as root).
2. Make a deploy key: `ssh-keygen -t ed25519 -f deploy_key -N ''`; append `deploy_key.pub` to
   `~deploy/.ssh/authorized_keys`.
3. In GitHub, create Environments `staging` (and `production`, ideally with required reviewers) and add
   secrets `VPS_HOST`, `VPS_USER`, `VPS_SSH_KEY` (the private key), `VPS_KNOWN_HOSTS` (the output of
   `ssh-keyscan <host>`, taken from a network you trust: the workflow refuses unknown hosts). Optional
   variable `DEPLOY_HEALTH_URL` (for example `https://api-staging.example.org/healthz`).
4. Run the workflow. It tests, builds, copies, updates and checks the public URL.

Tested here: `update.sh` against the real jar and PostgreSQL 16 with a fake `systemctl` that really
restarts the jar: a non-zip file refused; a good update (backup taken, `.prev` kept, healthy); a
valid jar that cannot start (rolled back to the good jar, healthy again, exit 1). `shellcheck` and
`actionlint` are clean; the sudo rule passes `visudo -c`. **Not run:** the workflow itself on GitHub
(no secrets, no VPS), real systemd restarts, the sudo rule on a server, the refuse-if-backup-fails
path, or a rollback after a schema migration.

## Verifying a deployment, first run (M41)
`FIRST_RUN.md` is the ordered checklist for the first real run. `verify.sh <url> [token]` prints
PASS/FAIL/SKIP per check and exits 1 on any FAIL.
Tested here against the local jar on PostgreSQL 16 over plain HTTP: all applicable checks pass; a
wrong token and a dead port give FAILs and exit 1. It found a mistake in my own script (it used a HEAD
request, and the backend only sets ETag/Cache-Control on GET, which is all the app uses; fixed).
**Not run:** the HTTPS, redirect and closed-port checks (they need a real server with a certificate);
the end-to-end run on a VPS itself.

## Optional: HSTS in the proxy

The app sends the other security headers itself (`SecurityHeaders`). HSTS ("always use HTTPS for this site")
belongs in the proxy, which knows it terminates HTTPS. With Caddy, inside the site block of `/etc/caddy/Caddyfile`:

```
	header Strict-Transport-Security "max-age=31536000"
```

then `sudo systemctl reload caddy`. Do it only once HTTPS works for good, because browsers will refuse plain HTTP
for a year afterwards. I have not run this against a real Caddy; `verify.sh` shows a WARN until the header is there.

## Log rotation when started with `dev-run.sh`

`./dev-run.sh start` rotates the log (see the header of the script). To also rotate while the server keeps
running for weeks, add a daily cron entry (`crontab -e`):

```
17 3 * * * cd /path/to/deploy && ./dev-run.sh rotate
```

A log of `LOG_MAX_MB` (default 20) or more is copied to `bhakti-dev.log.<timestamp>` and emptied in place, and
copies older than `BHAKTI_PRIVACY_LOG_DAYS` (default 30) are deleted. Tested with a writer that kept appending
during the rotation; not run from cron on a real server.
