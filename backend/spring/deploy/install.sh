#!/usr/bin/env bash
# Sets up the Bhakti backend on a fresh Ubuntu 24.04 VPS (phases 1-4 of docs/DEPLOY_VPS.md).
# Idempotent: safe to run again; it never overwrites /opt/bhakti/config/application.properties or the database password.
#
#   sudo DOMAIN=api-staging.example.org JAR=./bhakti-backend-0.1.0.jar [DEPLOY_USER=deploy] ./install.sh
#
# Not covered (do by hand, see the plan): SSH hardening, DNS, copying backups off the server.
set -euo pipefail

: "${DOMAIN:?set DOMAIN, e.g. api-staging.example.org}"
: "${JAR:?set JAR to the built bootJar path}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_DIR=/opt/bhakti
CONFIG_DIR=$APP_DIR/config
CONFIG_FILE=$CONFIG_DIR/application.properties

[ "$(id -u)" -eq 0 ] || { echo "run as root (sudo)" >&2; exit 1; }
[ -f "$JAR" ] || { echo "jar not found: $JAR" >&2; exit 1; }
[[ "$DOMAIN" =~ ^[A-Za-z0-9.-]+$ ]] || { echo "bad DOMAIN" >&2; exit 1; }

echo "== packages"
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq openjdk-17-jre-headless postgresql ufw curl debian-keyring debian-archive-keyring apt-transport-https gpg
if ! command -v caddy >/dev/null; then
  curl -fsSL https://dl.cloudsmith.io/public/caddy/stable/gpg.key | gpg --dearmor -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg
  curl -fsSL https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt >/etc/apt/sources.list.d/caddy-stable.list
  apt-get update -qq
  apt-get install -y -qq caddy
fi

echo "== app user and directory"
id bhakti >/dev/null 2>&1 || useradd --system --home "$APP_DIR" --shell /usr/sbin/nologin bhakti
install -d -o bhakti -g bhakti -m 750 "$APP_DIR"

echo "== secrets and config file (properties, no environment variables)"
install -d -o root -g bhakti -m 750 "$CONFIG_DIR"
if [ ! -f "$CONFIG_FILE" ]; then
  DB_PASS="$(openssl rand -hex 24)"
  # Production: no dev profile (only forecasts approved in /admin are served).
  sed -e "s|^spring.datasource.password=.*|spring.datasource.password=$DB_PASS|" \
      -e "s|^bhakti.admin.reviewers=.*|bhakti.admin.reviewers=Reviewer1=$(openssl rand -hex 16),Reviewer2=$(openssl rand -hex 16)|" \
      -e "/^spring.profiles.active=/d" \
      "$HERE/config/application.properties.example" >"$CONFIG_FILE"
  chown root:bhakti "$CONFIG_FILE"; chmod 640 "$CONFIG_FILE"
  echo "created $CONFIG_FILE (reviewer tokens are inside; rename the reviewers there)"
else
  echo "keeping existing $CONFIG_FILE"
fi
DB_PASS="$(sed -n 's/^spring.datasource.password=//p' "$CONFIG_FILE" | tail -1)"

echo "== database"
if ! sudo -u postgres psql -tAc "SELECT 1 FROM pg_roles WHERE rolname='bhakti'" | grep -q 1; then
  sudo -u postgres psql -v ON_ERROR_STOP=1 -c "CREATE ROLE bhakti LOGIN PASSWORD '$DB_PASS'"
fi
sudo -u postgres psql -tAc "SELECT 1 FROM pg_database WHERE datname='bhakti'" | grep -q 1 \
  || sudo -u postgres createdb -O bhakti bhakti

echo "== jar"
if [ -f "$APP_DIR/bhakti.jar" ] && ! cmp -s "$JAR" "$APP_DIR/bhakti.jar"; then
  cp -p "$APP_DIR/bhakti.jar" "$APP_DIR/bhakti.jar.prev"
fi
install -o bhakti -g bhakti -m 640 "$JAR" "$APP_DIR/bhakti.jar"

echo "== service"
install -m 644 "$HERE/bhakti.service" /etc/systemd/system/bhakti.service
systemctl daemon-reload
systemctl enable bhakti >/dev/null
systemctl restart bhakti

echo "== nightly backup"
apt-get install -y -qq rsync >/dev/null
install -m 750 -o root -g root "$HERE/backup.sh" "$HERE/restore.sh" "$HERE/update.sh" "$APP_DIR/"
install -m 644 "$HERE/bhakti-backup.service" "$HERE/bhakti-backup.timer" /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now bhakti-backup.timer >/dev/null

# Optional: let the CI deploy user run exactly one command as root (see deploy/README.md).
if [ -n "${DEPLOY_USER:-}" ]; then
  echo "== sudo rule for $DEPLOY_USER"
  [[ "$DEPLOY_USER" =~ ^[a-z_][a-z0-9_-]*$ ]] || { echo "bad DEPLOY_USER" >&2; exit 1; }
  rule="$DEPLOY_USER ALL=(root) NOPASSWD: $APP_DIR/update.sh /tmp/bhakti-new.jar"
  printf '%s\n' "$rule" >/etc/sudoers.d/bhakti-deploy.tmp
  visudo -cf /etc/sudoers.d/bhakti-deploy.tmp >/dev/null
  chmod 440 /etc/sudoers.d/bhakti-deploy.tmp
  mv /etc/sudoers.d/bhakti-deploy.tmp /etc/sudoers.d/bhakti-deploy
fi

echo "== Caddy"
sed "s|^api-staging.example.org|$DOMAIN|" "$HERE/Caddyfile" >/etc/caddy/Caddyfile
systemctl reload caddy || systemctl restart caddy

echo "== firewall (22, 80, 443 only)"
ufw allow 22/tcp >/dev/null; ufw allow 80/tcp >/dev/null; ufw allow 443/tcp >/dev/null
ufw --force enable >/dev/null

echo "== health check"
for _ in $(seq 1 30); do
  if curl -fsS http://127.0.0.1:8787/healthz >/dev/null 2>&1; then
    echo "app is up: $(curl -fsS http://127.0.0.1:8787/healthz)"
    echo "next: curl https://$DOMAIN/healthz (DNS must point here), then open https://$DOMAIN/admin"
    exit 0
  fi
  sleep 2
done
echo "app did not become healthy; see: journalctl -u bhakti -n 100" >&2
exit 1
