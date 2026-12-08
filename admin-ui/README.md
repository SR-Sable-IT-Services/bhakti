# Bhakti admin UI

React + TypeScript + Vite single-page app for reviewing forecasts (U1 + U2 of `docs/ADMIN_UI_PLAN.md`).
Talks to the existing `/admin/api/**` of the Spring backend; no backend change needed.

- **Sign in** with a reviewer token (kept only in `sessionStorage`).
- **Dashboard:** counts, coverage of the next 14 days, "Draft all 12 rashis", job status.
- **Browse, Dinvishesh, History, Tools:** fix or take down any entry, review Dinvishesh items, see who did what, render voice, back up and restore.
- **Review:** drafts grouped by date; Marathi and English side by side (stacked on a phone); edit, approve,
  reject with a reason, "Approve all" per date (entries with errors are skipped). Keys: `J`/`K` next/previous,
  `A` approve, `R` jump to the reject reason. Editing sends the entry back to draft, so "Save and approve" saves first.

```bash
npm install
BHAKTI_BACKEND=http://127.0.0.1:8787 npm run dev   # http://localhost:5173/admin/ (proxies the API)
npm test                                             # unit/component tests (Vitest)
npm run build                                        # dist/, served under /admin/
BASE=... API=... TOKEN=... [REVIEWER=Name] npm run e2e   # Playwright against a running jar (not the dev profile); BASE is the server root, REVIEWER is the name the token belongs to (default Asha)
BASE=... TOKEN=... npm run a11y                      # axe accessibility scan of every screen
```
Uses `HashRouter`, so `/admin` and `/admin/` both work. To ship it: `scripts/build-admin-ui.sh` (builds, tests, copies into `backend/spring/src/main/resources/static/admin`), commit the result, rebuild the jar. CI fails if that committed copy is stale.
