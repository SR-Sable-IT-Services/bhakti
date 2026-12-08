#!/usr/bin/env bash
# Builds admin-ui and copies the result into the Spring jar's static files
# (backend/spring/src/main/resources/static/admin). The output is committed, so building the jar
# (including the Docker build) needs no Node. CI re-runs this and fails if the committed copy is stale.
#   scripts/build-admin-ui.sh
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=backend/spring/src/main/resources/static/admin
(cd admin-ui && npm ci && npm test && npm run build)
# Keep the old page (legacy.html); replace only what the new UI produces.
rm -rf "$OUT/assets" "$OUT/index.html" "$OUT/favicon.svg"
cp -r admin-ui/dist/. "$OUT/"
echo "copied admin-ui/dist -> $OUT"
