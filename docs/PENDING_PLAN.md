# Pending work and plan (as of M74)

Legend: **You** = needs a decision, account or device from you. **Me** = I can do it in code. **Both** = I prepare, you verify.

## A. Verify what is already built (nothing below has been run on a phone)
| # | Item | Who | Done when |
|---|---|---|---|
| A1 | Install the latest staging APK (M73); run `docs/DEVICE_TEST.md`. New since then to look at: text size, appearance, offline notice, widget, onboarding back button | You | Checklist ticked, issues sent to me |
| A2 | Spoken notification at the chosen time, screen locked (exact alarm + full-screen intent, M44) | You | Voice starts without a tap; if not, tell me phone model and what appears |
| A3 | Restart the VPS with the newest jar (`deploy/dev-run.sh restart`), then `deploy/verify.sh <url> <reviewer token>` and `scripts/preflight.sh` | You | Both pass; the coverage warning names the days still to approve |
| A4 | Approve forecasts and Dinvishesh in the React admin at `/admin` (M52–M59); confirm they show in the app (M47 re-check, M48 pull-to-refresh) | You | Day shows a forecast, not "no forecast yet" |
| A5 | Try pickers: date, rashi, calendar day, week screen, share sheet, test notification | You | Works on a real phone |

## B. Backend and content (before real users)
| # | Item | Who |
|---|---|---|
| B1 | Production profile: `bhakti.admin.reviewers`, PostgreSQL (or keep H2 + nightly `backup.sh`), `config/application.properties` complete | You (I can review the file) |
| B2 | Choose forecast text source: templates (default) or Claude (`bhakti.content.provider=anthropic`, `bhakti.anthropic.api-key`, `bhakti.content.drafting.enabled=true`) | You |
| B3 | Daily routine: approve next 7 days of forecasts and 2 weeks of weekly outlooks | You |
| B4 | Wikipedia Dinvishesh import (`bhakti.content.ingest.enabled=true`, `bhakti.wikimedia.contact`) and approvals | You |
| B5 | Optional Google TTS key for server-rendered Marathi voice | You |
| B6 | Test backup and restore on the server | You |
| B7 | Astrologer review of Panchang numbers, festival list, forecast wording | You |

## C. Launch blockers (`docs/LAUNCH.md`)
| # | Item | Who |
|---|---|---|
| C1 | Operator name and support email: set `BHAKTI_PRIVACY_*` on the VPS (privacy page is served at `/privacy`, M55), then I put the URL and email into `app/config/prod.json` and staging, and rerun `scripts/preflight.sh` | You, then me |
| C2 | Legal review of the privacy text (it is a template) | You |
| C3 | Real app icon (replace placeholder in `design/make_icons.py` or supply art) | You / Me |
| C4 | Release signing keys and Play Console account; store listing text and screenshots (`docs/store/`) | You |
| C5 | Play forms: data safety, target audience; declare exact-alarm and full-screen-intent use if prompted | Both |
| C6 | iOS: only if shipping (Apple account, bundle, TestFlight) | You |
| C7 | Native-speaker review of the Marathi strings I wrote: fill in `docs/MARATHI_REVIEW.md` (M61; regenerate with `scripts/marathi-review.py`) | You |

## D. Product and engineering backlog (my side)
| # | Item | Notes |
|---|---|---|
| D1 | (done in M51 partly: returning to the app re-plans notifications from fresh data) | |
| D2 | (done in M51) | |
| D3 | Fallback if Android blocks the full-screen launch | Currently heads-up + tap to play; the prod build drops the full-screen permission (M59) |
| D4 | Onboarding polish | Done in M62 (back button, double-tap guard); more is optional |
| D5 | Home-screen widget polish | Done in M63; more is optional |
| D6 | Firebase analytics wiring (`FIREBASE_*` values) | Only if you want telemetry |
| D7 | Unused Firebase backend: documented as not in use (M75, with the steps to delete it). Deleting it is your call | Decision for you |
| D8 | `scripts/full-check.sh` runs every suite and the app-against-backend contract tests locally (M65); the GitHub workflows themselves have never run | Me |
| D9 | Done since M60: text size (M69), appearance (M71), offline notice (M72), CI trigger fixes (M66–M68) | Me |

## Suggested order
1. **This week:** A1–A5 (you test) while I fix whatever you find. Do B1–B3 on the server.
2. **Next:** C1, C3, C7, B7 in parallel (these have the longest lead time).
3. **Then:** C4–C5, internal testing track, fix round.
4. **Launch:** closed beta, then production; watch crashes and notification delivery on varied phones.

## What I need from you first
1. The result of A2 on your phone.
2. Whether forecasts will come from templates or Claude (B2).
3. Support email and the host for the privacy page (C1).
4. Whether you ship iOS (C6).
