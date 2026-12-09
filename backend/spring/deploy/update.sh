#!/usr/bin/env bash
# Installs a new jar, restarts the service and checks health. If the new version does not
# become healthy, puts the previous jar back and restarts it (exit 1).
#
#   sudo /opt/bhakti/update.sh /tmp/bhakti-new.jar
#
# A backup is taken first and the update is refused if it fails: database migrations (Flyway)
# only go forward, so rolling back the jar does not undo a migration. If a new version migrated
# the schema and then failed, restore the pre-update dump with restore.sh.
set -euo pipefail

new="${1:?usage: update.sh <new.jar>}"
APP_DIR="${APP_DIR:-/opt/bhakti}"
CONFIG_FILE="${CONFIG_FILE:-$APP_DIR/config/application.properties}"
SYSTEMCTL="${SYSTEMCTL:-systemctl}"
HEALTH_WAIT="${HEALTH_WAIT:-90}"
OWNER="${OWNER:-bhakti}"
port="$(sed -n 's/^server\.port=//p' "$CONFIG_FILE" 2>/dev/null | tail -1)"; port="${port:-8787}"
jar="$APP_DIR/bhakti.jar"

[ -f "$new" ] || { echo "no such file: $new" >&2; exit 1; }
unzip -tqq "$new" >/dev/null 2>&1 || { echo "not a valid jar/zip: $new" >&2; exit 1; }
unzip -p "$new" META-INF/MANIFEST.MF 2>/dev/null | grep -q '^Main-Class:' \
  || { echo "jar has no Main-Class (is it the bootJar, not the -plain jar?)" >&2; exit 1; }

healthy() {
  for _ in $(seq 1 $((HEALTH_WAIT / 2))); do
    curl -fsS -m 3 "http://127.0.0.1:$port/healthz" >/dev/null 2>&1 && return 0
    sleep 2
  done
  return 1
}

echo "== backup before update"
"$APP_DIR/backup.sh" || { echo "backup failed; refusing to update" >&2; exit 1; }

echo "== install"
had_old=0
if [ -f "$jar" ]; then had_old=1; cp -p "$jar" "$jar.prev"; fi
install -o "$OWNER" -g "$OWNER" -m 640 "$new" "$jar.new" 2>/dev/null || install -m 640 "$new" "$jar.new"
mv -f "$jar.new" "$jar"

echo "== restart"
"$SYSTEMCTL" restart bhakti
if healthy; then
  echo "update ok: $(curl -fsS "http://127.0.0.1:$port/healthz")"
  exit 0
fi

echo "new version is not healthy" >&2
if [ "$had_old" = 1 ]; then
  echo "== rolling back to the previous jar" >&2
  mv -f "$jar.prev" "$jar"
  "$SYSTEMCTL" restart bhakti
  if healthy; then
    echo "rolled back; previous version is running. Check: journalctl -u bhakti -n 100" >&2
  else
    echo "ROLLBACK ALSO UNHEALTHY. If the schema was migrated, restore the pre-update dump with restore.sh" >&2
  fi
fi
exit 1
