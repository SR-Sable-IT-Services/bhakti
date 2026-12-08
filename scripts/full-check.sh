#!/usr/bin/env bash
# Runs every local check in one go: app format/analyze/tests, backend tests, admin UI tests and
# build freshness, then the app's contract tests against the real backend jar (strict and dev mode).
# Usage: scripts/full-check.sh        (needs Flutter on PATH, Java 17, Node)
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PORT=18099
step() { echo; echo "== $1"; }

step "repository: no secrets tracked"
"$ROOT/scripts/secret-scan.sh"

step "app: format, analyze, tests"
(cd "$ROOT/app" && dart format --set-exit-if-changed lib test >/dev/null && flutter analyze && flutter test)

step "backend: tests and jar"
(cd "$ROOT/backend/spring" && ./gradlew -q test bootJar)

step "admin UI: tests and committed build is current"
(cd "$ROOT/admin-ui" && npx vitest run)
bash "$ROOT/scripts/build-admin-ui.sh" >/dev/null
git -C "$ROOT" diff --exit-code --stat -- backend/spring/src/main/resources/static/admin

JAR="$(ls "$ROOT"/backend/spring/build/libs/*.jar | grep -v plain | head -1)"
contract() {
  # In-memory database: nothing is written to the working tree.
  SPRING_DATASOURCE_URL="jdbc:h2:mem:fullcheck$RANDOM;MODE=PostgreSQL;DB_CLOSE_DELAY=-1" \
    java -jar "$JAR" --server.port=$PORT "${@:2}" >/dev/null 2>&1 &
  local pid=$!
  trap 'kill $pid 2>/dev/null || true' RETURN
  for _ in $(seq 60); do curl -sf "localhost:$PORT/healthz" >/dev/null && break; sleep 1; done
  (cd "$ROOT/app" && BHAKTI_API="http://localhost:$PORT" $1 flutter test test/contract)
  kill $pid 2>/dev/null || true; wait $pid 2>/dev/null || true
}
step "contract tests: app against the backend (strict, no approved content)"
contract "env"
step "contract tests: app against the backend (dev profile, forecasts expected)"
contract "env BHAKTI_EXPECT_FORECASTS=1" --spring.profiles.active=dev
echo; echo "All checks passed."
