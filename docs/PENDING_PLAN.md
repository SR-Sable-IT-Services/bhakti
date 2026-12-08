# Pending work and plan (as of M50)

Legend: **You** = needs a decision, account or device from you. **Me** = I can do it in code. **Both** = I prepare, you verify.

## A. Verify what is already built (nothing below has been run on a phone)
| # | Item | Who | Done when |
|---|---|---|---|
| A1 | Install the latest staging APK; run `docs/DEVICE_TEST.md` | You | Checklist ticked, issues sent to me |
| A2 | Spoken notification at the chosen time, screen locked (exact alarm + full-screen intent, M44) | You | Voice starts without a tap; if not, tell me phone model and what appears |
| A3 | Backend reachable at `https://products.quantum-stack.com`: `/v1/bundle` returns data | You | `verify.sh` passes on the VPS |
| A4 | Approve forecasts and Dinvishesh at `/admin`; confirm they show in the app (M47 re-check, M48 pull-to-refresh) | You | Day shows a forecast, not "no forecast yet" |
| A5 | Try pickers: date, rashi, calendar day, week screen, share sheet, test notification | You | Works on a real phone |

## B. Backend and content (before real users)
| # | Item | Who |
|---|---|---|
| B1 | Production profile: `REVIEW_TOKEN`, PostgreSQL (or keep H2 + nightly `backup.sh`), `bhakti.env` complete | You (I can review the file) |
| B2 | Choose forecast text source: templates (default) or Claude (`BHAKTI_PROVIDER=anthropic`, `ANTHROPIC_API_KEY`, `BHAKTI_DRAFTING=true`) | You |
| B3 | Daily routine: approve next 7 days of forecasts and 2 weeks of weekly outlooks | You |
| B4 | Wikipedia Dinvishesh import (`BHAKTI_INGEST=true`, `BHAKTI_CONTACT`) and approvals | You |
| B5 | Optional Google TTS key for server-rendered Marathi voice | You |
| B6 | Test backup and restore on the server | You |
| B7 | Astrologer review of Panchang numbers, festival list, forecast wording | You |

## C. Launch blockers (`docs/LAUNCH.md`)
| # | Item | Who |
|---|---|---|
| C1 | Operator name, support email, privacy-policy URL into `app/config/prod.json` (and staging) | You, then me to wire/test |
| C2 | Legal review of the privacy text (it is a template) | You |
| C3 | Real app icon (replace placeholder in `design/make_icons.py` or supply art) | You / Me |
| C4 | Release signing keys and Play Console account; store listing text and screenshots (`docs/store/`) | You |
| C5 | Play forms: data safety, target audience; declare exact-alarm and full-screen-intent use if prompted | Both |
| C6 | iOS: only if shipping (Apple account, bundle, TestFlight) | You |
| C7 | Native-speaker review of every Marathi string I wrote (M42–M50) | You |

## D. Product and engineering backlog (my side)
| # | Item | Notes |
|---|---|---|
| D1 | Keep notification text fresh when a forecast is approved after scheduling | Today it updates on next background refresh |
| D2 | Auto-refresh an open day when the app resumes | Pull-to-refresh exists |
| D3 | Fallback if Android blocks the full-screen launch | Currently heads-up + tap to play |
| D4 | Onboarding polish beyond the step counter | Optional |
| D5 | Home-screen widget polish | Optional |
| D6 | Firebase analytics wiring (`FIREBASE_*` values) | Only if you want telemetry |
| D7 | Remove or document the unused Firebase backend | Decision for you |
| D8 | CI: keep analyze/test green, release workflow dry run | Me |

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
