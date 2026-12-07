# Deploy files (plain jar, no Docker)

Plan and rationale: `docs/DEPLOY_VPS.md`.

| File | Goes to | Purpose |
|---|---|---|
| `install.sh` | run once, as root | packages, `bhakti` user, PostgreSQL role+db, secrets, jar, systemd, Caddy, firewall, health check |
| `bhakti.service` | `/etc/systemd/system/` | runs `/opt/bhakti/bhakti.jar` with `/etc/bhakti.env` |
| `bhakti.env.example` | `/etc/bhakti.env` (600) | settings; `install.sh` fills in random passwords/tokens |
| `backup.sh`, `restore.sh` | `/opt/bhakti/` | nightly `pg_dump` + app export; restore from a dump |
| `bhakti-backup.service/.timer` | `/etc/systemd/system/` | runs the backup at 03:15 IST |
| `Caddyfile` | `/etc/caddy/Caddyfile` | HTTPS for your domain, proxy to 127.0.0.1:8787 |

```bash
cd backend/spring && ./gradlew bootJar          # on your laptop or CI (Java 17)
scp -r deploy build/libs/bhakti-backend-0.1.0.jar you@vps:~/
ssh you@vps 'cd ~ && sudo DOMAIN=api-staging.example.org JAR=./bhakti-backend-0.1.0.jar ./deploy/install.sh'
```

Re-running `install.sh` with a new jar updates it and keeps the previous one as `bhakti.jar.prev`
(rollback: copy it back over `bhakti.jar`, `systemctl restart bhakti`). It never overwrites
`/etc/bhakti.env` or the database password.

## What was checked, and what was not
Checked here (Java 21 container, PostgreSQL 16): `bash -n` and `shellcheck` on the script;
`systemd-analyze verify` on the unit (with the user/jar paths swapped for ones that exist here);
the SQL that creates the role and database; the real jar started from the generated env file against
that PostgreSQL (Flyway ran, `/healthz` 200, `/admin/api/status` 401 without a token and 200 with a
reviewer token, public API 200); with `SERVER_ADDRESS=127.0.0.1` it listens on loopback only, without it
on 0.0.0.0.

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
