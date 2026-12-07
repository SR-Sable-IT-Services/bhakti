# Forecast content pipeline (AI draft -> human review -> publish)

Nothing reaches users unless a named human reviewer approved it.

```
facts.mjs      real Panchang + Chandra bala (Moon's house from the natal rashi)
   |
generate.mjs   provider drafts mr+en text -> validate.mjs -> store as `draft`
   |             providers: anthropic (Claude), template (offline/dev)
review-server  reviewer edits / approves / rejects (http://127.0.0.1:8788)
   |
store.mjs      only `approved` entries are served by the API
```

## Daily operation

```bash
cd backend/content && npm ci

# 1. Draft next week (needs credentials: `ant auth login` or ANTHROPIC_API_KEY)
node generate.mjs --date 2026-12-08 --days 7

# 2. Review (token = any 12+ character secret you choose)
REVIEW_TOKEN=<secret> node review-server.mjs      # then open http://127.0.0.1:8788

# 3. The API serves what was approved
CONTENT_DIR=backend/content/data node ../mock/server.mjs
```

Local development without an API key: `node seed-dev.mjs 2026-12-08 14` fills the store with
template text auto-approved as `dev-auto`. Never use it on a real store.

## Rules the pipeline enforces
- The model sees only the generated facts (no invented planetary positions) and a strict style guide
  (`prompt.mjs`): no death/illness/accident/legal predictions, no certainties, no money amounts.
- `validate.mjs` blocks approval on banned phrases, wrong script (Marathi must be Devanagari),
  length limits, and missing fields. Warnings (e.g. mentions money) are shown to the reviewer.
- Editing an approved entry returns it to `draft`; it is unpublished until re-approved.
- Every action is recorded in `history` with who and when.
- The reviewer tool binds to 127.0.0.1 and requires `REVIEW_TOKEN`. Put real authentication in front
  of it before exposing it beyond a trusted machine.

## Model
`BHAKTI_MODEL` (default `claude-opus-5-5`). Requests use structured output (JSON schema), medium
effort and the server-side refusal fallback. `claude-sonnet-5-5` is cheaper if you want to trade cost
for quality; the reviewer step is the quality gate either way.
