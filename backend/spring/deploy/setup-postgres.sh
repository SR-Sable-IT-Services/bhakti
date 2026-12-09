#!/usr/bin/env bash
# PostgreSQL on this machine for the Bhakti backend: database "bhakti", user "bhakti", reachable on
# localhost only. Safe to run again (it never drops anything).
#
#   sudo ./setup-postgres.sh                                        # prints the three settings
#   sudo ./setup-postgres.sh --properties config/application.properties   # writes them into that file instead
#
# The file is Spring Boot's own config/application.properties next to the jar: it is created if missing, other
# lines in it are left alone, and it is set to mode 600.
#
# Optional environment: BHAKTI_DB_PASSWORD (choose the password; otherwise one is generated for a new
# user and an existing user's password is left alone), DB_NAME and DB_USER (both default to bhakti).
set -euo pipefail

DB_NAME="${DB_NAME:-bhakti}"
DB_USER="${DB_USER:-bhakti}"
PROPS=""
if [ "${1:-}" = "--properties" ]; then PROPS="${2:?usage: $0 --properties <file>}"; fi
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

if [ -n "$PROPS" ]; then
  [ -n "$PW" ] || { echo "the user already existed, so there is no password to write: rerun with BHAKTI_DB_PASSWORD=<password>"; exit 1; }
  mkdir -p "$(dirname "$PROPS")"
  touch "$PROPS"
  # Drop earlier datasource lines (also commented ones), then append ours.
  cp -p "$PROPS" "$PROPS.bak"
  grep -vE '^[[:space:]]*#?[[:space:]]*spring\.datasource\.(url|username|password)[[:space:]]*=' "$PROPS.bak" >"$PROPS" || true
  {
    echo "spring.datasource.url=$URL"
    echo "spring.datasource.username=$DB_USER"
    echo "spring.datasource.password=$PW"
  } >>"$PROPS"
  chmod 600 "$PROPS"
  # Created by root through sudo: hand the file back to whoever owns its folder (the user who runs the jar).
  owner="$(stat -c '%u:%g' "$(dirname "$PROPS")")"; chown "$owner" "$PROPS" "$PROPS.bak" 2>/dev/null || true
  echo "== wrote the datasource settings to $PROPS (previous copy: $PROPS.bak); restart the backend to use them"
else
  echo "== put these in config/application.properties next to the jar (chmod 600), then restart the backend"
  echo "spring.datasource.url=$URL"
  echo "spring.datasource.username=$DB_USER"
  if [ "$NEW_USER" = yes ] || [ -n "$PW" ]; then echo "spring.datasource.password=$PW"; else echo "spring.datasource.password=<the password you set earlier>"; fi
fi
