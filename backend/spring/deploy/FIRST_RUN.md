# First real run on a VPS (M41 checklist)

Do these in order; stop at the first failure and read the "if it fails" line. Plan and background:
`docs/DEPLOY_VPS.md`. Nothing here has been run by me: I had no server. Expect to fix small things.

1. **Server and DNS.** Ubuntu 24.04 VPS, 2 GB RAM; `A` record `api-staging.<domain>` -> the VPS IP;
   `dig +short api-staging.<domain>` shows it. SSH keys only, root login off.
   *If DNS is not ready, Caddy cannot get a certificate: wait, then `systemctl reload caddy`.*
2. **Build the jar** on your laptop: `cd backend/spring && ./gradlew bootJar` (Java 17).
3. **Copy and install:**
   `scp -r deploy build/libs/bhakti-backend-0.1.0.jar you@vps:~/` then on the VPS
   `sudo DOMAIN=api-staging.<domain> JAR=./bhakti-backend-0.1.0.jar DEPLOY_USER=<ci user> ./deploy/install.sh`
   *If it fails:* read the last `==` heading it printed; it is safe to run again.
   *If "app did not become healthy":* `journalctl -u bhakti -n 100` (usual causes: wrong database
   password in `/opt/bhakti/config/application.properties`, Java missing, port in use).
4. **Get the reviewer tokens:** `sudo grep reviewers /opt/bhakti/config/application.properties`; rename the reviewers there and
   `sudo systemctl restart bhakti`.
5. **Verify from your laptop:** `backend/spring/deploy/verify.sh https://api-staging.<domain> <token>`
   All lines should PASS. *A FAIL on "port 8787/5432 reachable"* means the firewall is not active
   (`sudo ufw status`). *A FAIL on the certificate* usually means DNS or port 80/443 is blocked.
6. **Content:** open `https://api-staging.<domain>/admin`, sign in, draft and approve forecasts for at
   least the next 14 days. `verify.sh` prints a WARN until some daily forecasts are approved.
7. **Backups:** `sudo /opt/bhakti/backup.sh`, check `/var/backups/bhakti/`, check
   `systemctl list-timers bhakti-backup.timer`. Set `OFFSITE` and copy one dump to another machine,
   then rehearse `restore.sh` on a scratch database once.
8. **Point the app at it:** put `https://api-staging.<domain>` in `app/config/staging.json`
   (`API_BASE_URL`), build `flutter build apk --flavor staging --dart-define-from-file=config/staging.json`,
   install on a phone, and run `docs/DEVICE_TEST.md`.
9. **CI deploys (optional):** follow "Updating, by hand or from GitHub Actions" in `deploy/README.md`.
10. **Record what broke** and send it back: each item is a small fix.
