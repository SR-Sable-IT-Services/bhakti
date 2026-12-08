#!/usr/bin/env bash
# Launch-readiness check. Run from anywhere in the repo:
#   scripts/preflight.sh [https://api-host] [path/to/app-prod-release.apk]
# Prints PASS / FAIL / WARN per item and exits 1 if anything FAILS. WARN = decide before launch.
# Needs python3. With a base URL it also checks the live server; with an APK it checks the merged
# permissions (needs the Android SDK's aapt2: ANDROID_HOME or /root/android).
set -uo pipefail
cd "$(dirname "$0")/.."
base="${1:-}"; apk="${2:-}"
fail=0
pass() { echo "PASS  $1"; }
bad()  { echo "FAIL  $1"; fail=1; }
warn() { echo "WARN  $1"; }
cfg() { python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get(sys.argv[2],""))' "$1" "$2"; }

P=app/config/prod.json
echo "== App config ($P)"
[ "$(cfg $P FLAVOR)" = prod ] && pass "FLAVOR is prod" || bad "FLAVOR is not prod"
api="$(cfg $P API_BASE_URL)"
case "$api" in https://*) pass "API_BASE_URL is https ($api)" ;; *) bad "API_BASE_URL must be https (got '$api')" ;; esac
priv="$(cfg $P PRIVACY_POLICY_URL)"
case "$priv" in https://*) pass "PRIVACY_POLICY_URL set ($priv)" ;; *) bad "PRIVACY_POLICY_URL is empty or not https (the Play listing needs it)" ;; esac
email="$(cfg $P SUPPORT_EMAIL)"
case "$email" in *@*.*) pass "SUPPORT_EMAIL set" ;; *) bad "SUPPORT_EMAIL is empty or invalid" ;; esac
[ "$(cfg $P FULL_SCREEN_REMINDER)" = false ] && pass "FULL_SCREEN_REMINDER is false in prod" || bad "FULL_SCREEN_REMINDER should be false in prod (see docs/store/play-declarations.md)"
set_fb=0; for k in FIREBASE_API_KEY FIREBASE_APP_ID FIREBASE_PROJECT_ID FIREBASE_SENDER_ID; do [ -n "$(cfg $P $k)" ] && set_fb=$((set_fb+1)); done
case "$set_fb" in
  0) pass "Firebase is off (matches the privacy policy: no analytics)" ;;
  4) warn "Firebase is ON: update the privacy policy and the Play Data safety form first" ;;
  *) bad "Firebase values are partly set ($set_fb of 4): set all four or none" ;;
esac

echo "== Android"
grep -q 'USE_FULL_SCREEN_INTENT' app/android/app/src/prod/AndroidManifest.xml 2>/dev/null \
  && grep -q 'tools:node="remove"' app/android/app/src/prod/AndroidManifest.xml \
  && pass "prod manifest removes USE_FULL_SCREEN_INTENT" || bad "prod manifest does not remove USE_FULL_SCREEN_INTENT"
ver="$(grep -E '^version:' app/pubspec.yaml | awk '{print $2}')"
build="${ver#*+}"
[ "$build" -gt 1 ] 2>/dev/null && pass "version $ver" || warn "version is $ver: bump the build number (+N) for every Play upload"
if [ -f app/android/key.properties ] || [ -n "${BHAKTI_KEYSTORE_FILE:-}" ]; then pass "release signing key is configured"
else warn "no release signing key (app/android/key.properties or BHAKTI_KEYSTORE_*): a release build would use the debug key, which Play refuses"; fi
# The placeholder icon is the generated one: no way to tell by script, so remind.
warn "check the app icon on a real home screen and replace the generated one if it is not final (design/make_icons.py)"

if [ -n "$apk" ]; then
  echo "== APK ($apk)"
  AAPT="$(ls "${ANDROID_HOME:-/root/android}"/build-tools/*/aapt2 2>/dev/null | tail -1)"
  if [ -z "$AAPT" ] || [ ! -f "$apk" ]; then warn "cannot inspect the APK (no aapt2 or file missing)"
  else
    perms="$("$AAPT" dump permissions "$apk")"
    echo "$perms" | grep -q "package: com.sablesit.bhakti$" && pass "package is com.sablesit.bhakti" || bad "unexpected package name"
    for p in USE_FULL_SCREEN_INTENT AD_ID ACCESS_ADSERVICES; do
      echo "$perms" | grep -q "$p" && bad "APK still requests $p" || pass "APK does not request $p"
    done
  fi
fi

if [ -n "$base" ]; then
  echo "== Server ($base)"
  base="${base%/}"
  code() { curl -s -o /dev/null -m 15 -w '%{http_code}' "$@" || true; }
  [ "$(code "$base/healthz")" = 200 ] && pass "healthz answers 200" || bad "healthz does not answer 200"
  [ "$(code "$base/privacy")" = 200 ] && pass "/privacy is published" || bad "/privacy is not published (set the BHAKTI_PRIVACY_* values)"
  case "$priv" in "$base"/*) pass "PRIVACY_POLICY_URL points at this server" ;; ?*) warn "PRIVACY_POLICY_URL ($priv) is not on $base" ;; esac
  [ "$(code "$base/admin/api/status")" = 401 ] && pass "admin API refuses requests without a token" || bad "admin API is not protected (expected 401)"
  d="$(date -u +%F)"
  has="$(curl -s -m 15 "$base/v1/bundle?date=$d&lang=mr&rashi=mesha&location=pune" | python3 -c 'import sys,json; print(any(c["type"]=="rashi_prediction" for c in json.load(sys.stdin)["cards"]))' 2>/dev/null || echo "")"
  [ "$has" = True ] && pass "today has an approved forecast" || warn "today has no approved forecast: approve some in /admin before users arrive"
fi

echo
[ "$fail" = 0 ] && echo "preflight: no blockers (read the WARN lines)" || echo "preflight: BLOCKERS above"
exit "$fail"
