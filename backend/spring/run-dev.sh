#!/usr/bin/env bash
# Starts the dev API on port 8787 (override with PORT) and prints the address
# to type into the app's "Server address" field on a phone.
set -euo pipefail
cd "$(dirname "$0")"
PORT="${PORT:-8787}"
echo "Emulator: http://10.0.2.2:$PORT   (already the dev build's default)"
for ip in $(hostname -I 2>/dev/null || true); do
  case "$ip" in
    *:*) ;;  # skip IPv6
    *) echo "Phone on the same Wi-Fi: http://$ip:$PORT" ;;
  esac
done
exec ./gradlew bootRun --console=plain
