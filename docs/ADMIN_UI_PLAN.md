# Admin UI (React) plan

## Is approval mandatory?
Yes in production: only **approved** forecasts and Dinvishesh items reach the app; everything
else is invisible. Dev mode skips this for template text. Claude-written drafts always need a
human decision. Volume: 12 rashis × 7 days of daily forecasts plus 12 × 2 weekly ones, i.e. about
108 entries to read each week, in Marathi and English. That is too much for curl and the current
single-file page, so a proper review screen is worth building.

## What exists
`/admin` is a static page (`backend/spring/src/main/resources/static/admin/index.html`) and a
token-guarded REST API (`/admin/api/**`): status, entries (list/edit/approve/reject), draft,
voice render, export/import, Dinvishesh import/list/approve/reject. Per-reviewer tokens record who
approved. **The API already covers the UI; no backend change is needed to start.**

## Proposal
Single-page app: **React 19 + TypeScript + Vite**, TanStack Query for server state, React Router,
plain CSS (or Mantine if you prefer ready-made tables). Marathi text in Noto Sans Devanagari.
Built to static files and served by Spring under `/admin` (same origin, so no CORS, no extra
server). Dev uses the Vite proxy to the jar.

### Screens
1. **Sign in:** reviewer token (kept in memory + `sessionStorage`, never in the URL); shows who you
   are after the first call; handles 401 (wrong token) and 429 (too many tries) clearly.
2. **Dashboard:** `/status`: counts by status, a 14-day × 12-rashi coverage grid (green approved,
   amber draft, grey missing), provider and job health, buttons "Draft this day/week".
3. **Review queue:** all drafts, grouped by date, filter by rashi/period; side-by-side Marathi and
   English editor with character limits and lucky number/colour validation; Approve, Reject (with
   reason), Edit then Approve; keyboard shortcuts (J/K next, A approve, R reject); "approve all on
   this date" with a confirmation that lists what will go live.
4. **Browse and fix:** pick date or week, see all 12 rashis, edit an already approved entry (goes
   back to draft until re-approved).
5. **Dinvishesh:** pending Wikipedia/curated items with source link, approve/reject, bulk actions.
6. **Voice and tools:** render audio for approved days, export/import JSON backup.
7. **History:** who approved/rejected what and when (uses the existing reviewer field; add a
   small read endpoint if the list is not exposed yet).

### Safety rules
- HTTPS only; token as `Authorization: Bearer`; no token in logs or URLs.
- Destructive actions (import, reject all, force re-draft) need a typed confirmation.
- Same Content-Security-Policy as the app host; no third-party scripts.
- Rate limiting and 429 already exist on the server.

## Status
U1 and U2 built in `admin-ui/` (M53): sign-in, dashboard, review queue with editor, approve/reject, approve-all, keyboard shortcuts, desktop and phone layouts. U4 done (M56): History (who drafted/edited/approved/rejected what, with links; per-entry history in the editor), Tools (server voice rendering, backup download, restore with a typed OVERWRITE confirmation), axe accessibility run on every screen at desktop and phone width (0 serious findings after fixing button contrast and button names), and the old page is removed. Backend: new `GET /admin/api/activity`; review timestamps are now kept to the millisecond. The plan is complete apart from running it on your VPS. U3 done (M55): Browse (any day or week, all 12 rashis with status, edit a live entry with a warning, take it down, draft missing ones) and Dinvishesh (pending/approved/rejected tabs, month filter, approve/reject, approve all shown, Wikipedia fetch). The admin API now also returns each Dinvishesh item's source URL and license. Left for U4: voice, export/import, history, accessibility checks. U5 done (M54): the built app is part of the jar at `/admin`, the old page stays at `/admin/legacy.html`, and `/admin/` no longer 404s. Not yet run on your VPS. Decisions taken: both devices, approved entries go back to draft when edited, both languages shown.

## Milestones
| # | Scope | Verify by |
|---|---|---|
| U1 | Vite project in `admin-ui/`, sign-in, status dashboard, typed API client generated from `docs/api/openapi.yaml` | Vitest + running against the dev jar |
| U2 | Review queue with editor, approve/reject, keyboard shortcuts | Playwright run against the jar (draft → approve → app endpoint serves it) |
| U3 | Browse/fix by date and week, Dinvishesh screen | Playwright |
| U4 | Voice, export/import, history; accessibility and mobile layout | axe checks, phone-width screenshots |
| U5 | Gradle task copies `dist/` into `static/admin`; CI builds and tests it; replaces the old page; Caddy/Spring config for `/admin` without the trailing-slash 404 | CI green, `verify.sh` |

Estimated 4–5 working sessions. Order: U1, U2 first (that alone replaces curl for daily approvals).

## Open questions for you
1. How many reviewers, and do they work on phones or laptops? (decides the mobile layout priority)
2. Should an approved entry be editable directly, or always return to draft first? (plan assumes draft first)
3. Do you want Marathi-only review, or both languages shown for every entry? (plan: both)
4. Keep the old `/admin` page as a fallback until U5? (plan: yes)


