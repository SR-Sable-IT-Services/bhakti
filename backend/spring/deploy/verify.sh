#!/usr/bin/env bash
# Checks a deployed backend from the outside (run it from your laptop, not the VPS):
#
#   ./verify.sh https://products.quantum-stack.com [REVIEWER_TOKEN]
#
# Prints PASS/FAIL/SKIP per check; exit 1 if any FAIL. With a token it also checks that the
# admin API accepts it. Uses only curl (and python3 + pyyaml + jsonschema for the contract check).
# shellcheck disable=SC2015  # pass/bad never fail, so A && B || C is safe here
set -uo pipefail

base="${1:?usage: verify.sh <base-url> [reviewer-token]}"
base="${base%/}"
token="${2:-}"
fail=0
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
host="${base#*://}"; host="${host%%/*}"; host="${host%%:*}"
scheme="${base%%://*}"

pass() { echo "PASS  $1"; }
bad()  { echo "FAIL  $1"; fail=1; }
skip() { echo "SKIP  $1"; }
code() { curl -s -o /dev/null -m 15 -w '%{http_code}' "$@" || true; }

[ "$(code "$base/healthz")" = 200 ] && pass "healthz answers 200" || bad "healthz does not answer 200"

if [ "$scheme" = https ]; then
  # curl verifies the certificate chain and name by default; a bad certificate gives code 000.
  [ "$(code "$base/healthz")" = 200 ] && pass "HTTPS certificate is valid" || bad "HTTPS certificate not accepted"
  r="$(curl -s -o /dev/null -m 15 -w '%{http_code} %{redirect_url}' "http://$host/healthz" || true)"
  case "$r" in
    30[1278]\ https://*) pass "http redirects to https" ;;
    *) bad "http does not redirect to https (got: $r)" ;;
  esac
else
  skip "HTTPS checks (base URL is $scheme)"
fi

today="$(date -u +%F)"
c="$(code "$base/v1/calendar?month=${today%-*}&lang=mr&location=pune")"
[ "$c" = 200 ] && pass "public calendar answers 200" || bad "public calendar answered $c"

hdr="$(curl -s -D - -o /dev/null -m 15 "$base/v1/calendar?month=${today%-*}&lang=en&location=pune" || true)"
if echo "$hdr" | grep -qi '^etag:' && echo "$hdr" | grep -qi '^cache-control:.*max-age'; then
  pass "ETag and Cache-Control present"
else
  bad "ETag / Cache-Control missing"
fi

# The bare address leads to the admin UI (HomeController), with a relative Location that suits any proxy.
r="$(curl -s -o /dev/null -m 15 -w '%{http_code} %{redirect_url}' "$base/" || true)"
loc="$(curl -s -D - -o /dev/null -m 15 "$base/" | tr -d '\r' | sed -n 's/^[Ll]ocation: *//p')"
case "$r" in
  30[12]\ *) [ "$loc" = "/admin/" ] && pass "/ redirects to /admin/" || bad "/ redirects to '$loc' instead of /admin/" ;;
  *) bad "/ does not redirect to the admin UI (got: $r)" ;;
esac

# Browser hardening headers (the app sends them; a proxy in front must not strip them).
hdr="$(curl -s -D - -o /dev/null -m 15 "$base/admin/" || true)"
if echo "$hdr" | grep -qi '^content-security-policy:.*frame-ancestors' \
   && echo "$hdr" | grep -qi '^x-frame-options: *deny' \
   && echo "$hdr" | grep -qi '^x-content-type-options: *nosniff'; then
  pass "admin page carries the security headers and content security policy"
else
  bad "admin page is missing security headers (CSP, X-Frame-Options, nosniff)"
fi

if [ "$scheme" = https ]; then
  if curl -s -D - -o /dev/null -m 15 "$base/healthz" | grep -qi '^strict-transport-security:'; then
    pass "HSTS header present"
  else
    echo "WARN  no Strict-Transport-Security header (optional: add it in the proxy, see deploy/README.md)"
  fi
fi

[ "$(code "$base/admin/api/status")" = 401 ] && pass "admin API refuses requests without a token" \
  || bad "admin API does not answer 401 without a token (is it open?)"
if [ -n "$token" ]; then
  [ "$(code -H "Authorization: Bearer $token" "$base/admin/api/status")" = 200 ] \
    && pass "admin API accepts the reviewer token" || bad "admin API rejects the reviewer token"
  [ "$(code -H "Authorization: Bearer wrong-token-000000" "$base/admin/api/status")" = 401 ] \
    && pass "admin API rejects a wrong token" || bad "admin API accepts a wrong token"
  # Content readiness: users only see approved forecasts, so warn when days ahead are not fully approved.
  if command -v python3 >/dev/null; then
    cov="$(curl -s -m 15 -H "Authorization: Bearer $token" "$base/admin/api/status" | python3 -c '
import json, sys
try:
    s = json.load(sys.stdin)
except Exception:
    sys.exit(0)
gaps = [c["key"] for c in s.get("coverage", []) if c["period"] == "day" and c["approved"] < c["of"]]
print("ok" if not gaps else "gaps " + ", ".join(gaps))
' 2>/dev/null || true)"
    case "$cov" in
      ok) pass "all upcoming days have approved forecasts for every rashi" ;;
      gaps*) echo "WARN  days without full approved forecasts: ${cov#gaps }  (users see the Panchang but no rashi text; approve in /admin)" ;;
      *) skip "coverage check (status response not readable)" ;;
    esac
  fi
else
  skip "admin token checks (no token given)"
fi

c="$(code "$base/privacy")"
if [ "$c" = 200 ]; then pass "privacy policy is published at /privacy"
else echo "WARN  /privacy answered $c: set BHAKTI_PRIVACY_OPERATOR, BHAKTI_PRIVACY_EMAIL and BHAKTI_PRIVACY_LOG_DAYS before the store listing"; fi

# Only 80/443 (and 22) should be reachable from outside; the app and database must not be.
for port in 8787 5432; do
  if [ "$host" = localhost ] || [ "$host" = 127.0.0.1 ]; then skip "port $port closed (local target)"; continue; fi
  if timeout 5 bash -c "exec 3<>/dev/tcp/$host/$port" 2>/dev/null; then
    bad "port $port is reachable from the internet"
  else
    pass "port $port is not reachable"
  fi
done

if python3 -c 'import yaml, jsonschema' 2>/dev/null; then
  if python3 "$HERE/../../../scripts/check_openapi.py" "$base" >/dev/null 2>&1; then
    pass "responses match docs/api/openapi.yaml"
  else
    bad "responses do not match docs/api/openapi.yaml (run scripts/check_openapi.py $base for details)"
  fi
else
  skip "OpenAPI check (pip install pyyaml jsonschema)"
fi

# Content: the app shows nothing until a reviewer approves forecasts.
if [ -n "$token" ]; then
  approved="$(curl -s -m 15 -H "Authorization: Bearer $token" "$base/admin/api/status" \
    | python3 -c 'import sys,json; d=json.load(sys.stdin); print(sum(c["approved"] for c in d["coverage"] if c["period"]=="day"))' 2>/dev/null || echo "")"
  if [ -z "$approved" ]; then skip "approved forecast coverage (could not read status)"
  elif [ "$approved" -gt 0 ]; then pass "approved daily forecasts in the next days: $approved"
  else echo "WARN  no approved daily forecasts in the next days: the app will show no forecast until a reviewer approves some"; fi
fi

[ "$fail" = 0 ] && echo "all checks passed" || echo "SOME CHECKS FAILED"
exit "$fail"
