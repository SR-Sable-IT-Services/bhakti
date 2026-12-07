#!/usr/bin/env bash
# First/any staging deploy. Run on your own machine:
#   backend/firebase/deploy-staging.sh <staging-project-id>
set -euo pipefail
PROJECT="${1:?usage: deploy-staging.sh <staging-project-id>}"
cd "$(dirname "$0")"

command -v firebase >/dev/null || { echo "Install firebase-tools: npm i -g firebase-tools"; exit 1; }
firebase login:list | grep -q '@' || { echo "Run: firebase login"; exit 1; }

echo "== tests"
(cd functions && npm ci && npm test)

echo "== secret (skip if already set)"
if ! firebase functions:secrets:get ANTHROPIC_API_KEY --project "$PROJECT" >/dev/null 2>&1; then
  firebase functions:secrets:set ANTHROPIC_API_KEY --project "$PROJECT"
fi

echo "== deploy"
firebase deploy --only functions,firestore,hosting --project "$PROJECT"

echo "== smoke test"
sleep 10
node functions/scripts/smoke.mjs "https://${PROJECT}.web.app"

cat <<MSG

Next:
  1. cd functions && GOOGLE_CLOUD_PROJECT=$PROJECT npm run seed-curated
  2. Put https://${PROJECT}.web.app in app/config/staging.json
  3. Approve content: GOOGLE_CLOUD_PROJECT=$PROJECT REVIEW_TOKEN=<12+ chars> npm run review
  4. Optional first draft run now: firebase functions:shell, or wait for 01:30 IST
MSG
