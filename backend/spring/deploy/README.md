# Deploy files (plain jar, no Docker)

Plan and rationale: `docs/DEPLOY_VPS.md`.

| File | Goes to | Purpose |
|---|---|---|
| `install.sh` | run once, as root | packages, `bhakti` user, PostgreSQL role+db, secrets, jar, systemd, Caddy, firewall, health check |
| `bhakti.service` | `/etc/systemd/system/` | runs `/opt/bhakti/bhakti.jar` with `/etc/bhakti.env` |
| `bhakti.env.example` | `/etc/bhakti.env` (600) | settings; `install.sh` fills in random passwords/tokens |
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
