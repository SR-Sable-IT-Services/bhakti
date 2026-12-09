#!/usr/bin/env bash
# Restores a dump made by backup.sh into the app's database. DESTRUCTIVE: replaces the
# current content. Stops the service while restoring, starts it, and checks /healthz.
#
#   sudo ./restore.sh /var/backups/bhakti/bhakti-20261208-013000.sql.gz --yes
#
# Test a restore on a scratch database first (CONFIG_FILE=... pointing at it, SKIP_SERVICE=1).
set -euo pipefail

dump="${1:?usage: restore.sh <dump.sql.gz> --yes}"
[ "${2:-}" = "--yes" ] || { echo "this replaces the current database content; add --yes to confirm" >&2; exit 1; }
[ -f "$dump" ] || { echo "no such file: $dump" >&2; exit 1; }
gzip -t "$dump"

CONFIG_FILE="${CONFIG_FILE:-/opt/bhakti/config/application.properties}"
val() { sed -n "s/^${1//./\\.}=//p" "$CONFIG_FILE" | tail -1; }
url="$(val spring.datasource.url)"
[[ "$url" =~ ^jdbc:postgresql://([^:/]+)(:([0-9]+))?/([A-Za-z0-9_]+)$ ]] \
  || { echo "spring.datasource.url is not a PostgreSQL URL: $url" >&2; exit 1; }
export PGHOST="${BASH_REMATCH[1]}" PGPORT="${BASH_REMATCH[3]:-5432}" PGDATABASE="${BASH_REMATCH[4]}"
export PGUSER PGPASSWORD
PGUSER="$(val spring.datasource.username)"
PGPASSWORD="$(val spring.datasource.password)"
port="$(val server.port)"; port="${port:-8787}"

if [ "${SKIP_SERVICE:-0}" != 1 ]; then systemctl stop bhakti; fi
# Single transaction: either the whole dump applies or nothing changes.
gunzip -c "$dump" | psql -v ON_ERROR_STOP=1 --single-transaction -q -o /dev/null
echo "restored $dump into $PGDATABASE"

if [ "${SKIP_SERVICE:-0}" != 1 ]; then
  systemctl start bhakti
  for _ in $(seq 1 30); do
    curl -fsS "http://127.0.0.1:$port/healthz" >/dev/null 2>&1 && { echo "app healthy"; exit 0; }
    sleep 2
  done
  echo "app not healthy after restore; see journalctl -u bhakti -n 100" >&2
  exit 1
fi
