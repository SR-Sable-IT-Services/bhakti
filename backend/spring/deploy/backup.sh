#!/usr/bin/env bash
# Nightly backup: a PostgreSQL dump plus the app's own review-state export.
# Keeps KEEP_DAYS days locally; optionally copies off the server (a backup on the
# same disk is not a backup): set OFFSITE to an rsync/scp target, e.g. user@host:/backups/bhakti/
#
#   sudo ./backup.sh            (cron/systemd timer: see bhakti-backup.timer)
set -euo pipefail

CONFIG_FILE="${CONFIG_FILE:-/opt/bhakti/config/application.properties}"
BACKUP_DIR="${BACKUP_DIR:-/var/backups/bhakti}"
KEEP_DAYS="${KEEP_DAYS:-14}"
OFFSITE="${OFFSITE:-}"

# Read single values without sourcing the file (it is data, not code).
val() { sed -n "s/^${1//./\\.}=//p" "$CONFIG_FILE" | tail -1; }

url="$(val spring.datasource.url)"
[[ "$url" =~ ^jdbc:postgresql://([^:/]+)(:([0-9]+))?/([A-Za-z0-9_]+)$ ]] \
  || { echo "spring.datasource.url is not a PostgreSQL URL: $url" >&2; exit 1; }
export PGHOST="${BASH_REMATCH[1]}" PGPORT="${BASH_REMATCH[3]:-5432}" PGDATABASE="${BASH_REMATCH[4]}"
export PGUSER PGPASSWORD
PGUSER="$(val spring.datasource.username)"
PGPASSWORD="$(val spring.datasource.password)"
port="$(val server.port)"; port="${port:-8787}"
token="$(val bhakti.admin.reviewers | cut -d, -f1 | cut -d= -f2-)"
[ -n "$token" ] || token="$(val bhakti.admin.token)"

umask 077
install -d -m 700 "$BACKUP_DIR"
stamp="$(date -u +%Y%m%d-%H%M%S)"
dump="$BACKUP_DIR/bhakti-$stamp.sql.gz"
export_json="$BACKUP_DIR/bhakti-$stamp.export.json"

# --clean --if-exists --no-owner: restorable by the app's own role, no superuser needed.
pg_dump --clean --if-exists --no-owner --no-privileges | gzip -9 >"$dump.tmp"
mv "$dump.tmp" "$dump"
gzip -t "$dump"

# The review-state export is a second, database-independent copy. Failing here
# (app down, no token) must not hide that the dump succeeded.
if [ -n "$token" ] && curl -fsS -m 60 -H "Authorization: Bearer $token" \
     "http://127.0.0.1:$port/admin/api/export" -o "$export_json.tmp"; then
  mv "$export_json.tmp" "$export_json"
else
  rm -f "$export_json.tmp"
  echo "warning: app export skipped (app down or no token); the SQL dump is still good" >&2
fi

find "$BACKUP_DIR" -maxdepth 1 -type f -name 'bhakti-*' -mtime +"$KEEP_DAYS" -delete

if [ -n "$OFFSITE" ]; then
  rsync -a --chmod=F600 "$dump" "$export_json" "$OFFSITE" 2>/dev/null \
    || rsync -a --chmod=F600 "$dump" "$OFFSITE"
fi
echo "backup ok: $dump ($(du -h "$dump" | cut -f1))"
