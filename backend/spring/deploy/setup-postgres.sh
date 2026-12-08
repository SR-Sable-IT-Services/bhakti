#!/usr/bin/env bash
# PostgreSQL on this machine for the Bhakti backend: database "bhakti", user "bhakti", reachable on
# localhost only. Safe to run again (it never drops anything).
#
#   sudo ./setup-postgres.sh                      # prints the three settings for the env file
#   sudo ./setup-postgres.sh --env bhakti-dev.env # writes them into that env file instead
#
# Optional environment: BHAKTI_DB_PASSWORD (choose the password; otherwise one is generated for a new
# user and an existing user's password is left alone), DB_NAME and DB_USER (both default to bhakti).
set -euo pipefail

DB_NAME="${DB_NAME:-bhakti}"
DB_USER="${DB_USER:-bhakti}"
ENV_FILE=""
if [ "${1:-}" = "--env" ]; then ENV_FILE="${2:?usage: $0 --env <env file>}"; fi
[ "$(id -u)" = 0 ] || { echo "run as root: sudo $0 $*"; exit 1; }
[[ "$DB_NAME$DB_USER" =~ ^[a-z_][a-z0-9_]*$ ]] || { echo "DB_NAME and DB_USER: lowercase letters, digits, underscore"; exit 1; }

pg() { (cd / && runuser -u postgres -- psql -X -q -v ON_ERROR_STOP=1 "$@"); }

if ! command -v psql >/dev/null; then
  echo "== installing PostgreSQL"
  apt-get update -qq && apt-get install -y -qq postgresql >/dev/null
fi
echo "== service"
systemctl enable --now postgresql >/dev/null 2>&1 || true
for _ in $(seq 1 20); do pg -tAc 'SELECT 1' >/dev/null 2>&1 && break; sleep 1; done
pg -tAc 'SELECT 1' >/dev/null || { echo "PostgreSQL is not answering; check: systemctl status postgresql"; exit 1; }

listen="$(pg -tAc 'SHOW listen_addresses')"
case "$listen" in
  localhost|127.0.0.1|"localhost,127.0.0.1") ;;
  *) echo "WARNING: listen_addresses is '$listen'. Bhakti only needs localhost; consider restricting it (postgresql.conf)." ;;
esac

echo "== user and database"
PW="${BHAKTI_DB_PASSWORD:-}"
NEW_USER=no
if [ "$(pg -tAc "SELECT 1 FROM pg_roles WHERE rolname='$DB_USER'")" != 1 ]; then
  NEW_USER=yes
  [ -n "$PW" ] || PW="$(openssl rand -hex 16)"
  pg -v pw="$PW" <<SQL
CREATE ROLE "$DB_USER" LOGIN PASSWORD :'pw';
SQL
  echo "created user $DB_USER"
elif [ -n "$PW" ]; then
  pg -v pw="$PW" <<SQL
ALTER ROLE "$DB_USER" PASSWORD :'pw';
SQL
  echo "user $DB_USER exists; password changed to the one you gave"
else
  echo "user $DB_USER exists; password left alone"
fi
if [ "$(pg -tAc "SELECT 1 FROM pg_database WHERE datname='$DB_NAME'")" != 1 ]; then
  (cd / && runuser -u postgres -- createdb -O "$DB_USER" "$DB_NAME")
  echo "created database $DB_NAME"
else
  echo "database $DB_NAME exists"
fi

URL="jdbc:postgresql://localhost:5432/$DB_NAME"
if [ -n "$PW" ]; then
  echo "== checking the login over TCP"
  PGPASSWORD="$PW" psql -X -q -h localhost -U "$DB_USER" -d "$DB_NAME" -tAc 'SELECT 1' >/dev/null \
    || { echo "login as $DB_USER over localhost failed (pg_hba.conf must allow password login on 127.0.0.1)"; exit 1; }
  echo "login works"
fi

if [ -n "$ENV_FILE" ]; then
  [ -f "$ENV_FILE" ] || { echo "no such env file: $ENV_FILE"; exit 1; }
  [ -n "$PW" ] || { echo "the user already existed, so there is no password to write: rerun with BHAKTI_DB_PASSWORD=<password>"; exit 1; }
  # Drop earlier datasource lines (including the commented H2 example), then append ours.
  cp -p "$ENV_FILE" "$ENV_FILE.bak"
  grep -vE '^[[:space:]]*#?[[:space:]]*SPRING_DATASOURCE_(URL|USERNAME|PASSWORD)=' "$ENV_FILE.bak" >"$ENV_FILE"
  {
    echo "SPRING_DATASOURCE_URL=$URL"
    echo "SPRING_DATASOURCE_USERNAME=$DB_USER"
    echo "SPRING_DATASOURCE_PASSWORD=$PW"
  } >>"$ENV_FILE"
  chmod 600 "$ENV_FILE"
  echo "== wrote the datasource settings to $ENV_FILE (previous copy: $ENV_FILE.bak); restart the backend to use them"
else
  echo "== put these in the backend env file (chmod 600), then restart the backend"
  echo "SPRING_DATASOURCE_URL=$URL"
  echo "SPRING_DATASOURCE_USERNAME=$DB_USER"
  if [ "$NEW_USER" = yes ] || [ -n "$PW" ]; then echo "SPRING_DATASOURCE_PASSWORD=$PW"; else echo "SPRING_DATASOURCE_PASSWORD=<the password you set earlier>"; fi
fi
