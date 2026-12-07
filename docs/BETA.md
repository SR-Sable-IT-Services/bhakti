# Beta plan

Distribution: Firebase App Distribution (staging) to `internal-testers`, then
Play internal -> closed testing (Play requires a closed test with testers
before production for new personal accounts; check current rules).

## Before inviting testers
- [ ] Secrets and accounts per docs/RELEASE.md; real API URLs in config/*.json
- [ ] Backend deployed and the daily content pipeline producing approved bundles
- [ ] Astrologer reviews the festival/vrat rule list and a sample of forecasts
- [ ] Privacy policy filled in, hosted, linked in the store listing
- [ ] App icon (placeholder art) and screenshots (generated, see docs/store/screenshots; re-shoot after real art)

## Device checklist (nothing below has been verified on a device yet)
Start with the 30-minute first run in `docs/DEVICE_TEST.md`.
- [ ] Android 13/14/15: permission prompt, notification fires at set time
- [ ] Reboot: notifications still scheduled; airplane mode: cached days still notify
- [ ] Tap notification: opens Your Day, speaks; Marathi voice absent -> message shown
- [ ] Background top-up: leave the app unopened for 2+ days (airplane mode on, then off); Settings shows a recent "Last background update"; notifications for days 8-14 still exist
- [ ] Force-stop the app (Android): the OS may stop periodic jobs until the next launch, confirm the behaviour you see
- [ ] iOS: background refresh is best-effort and may run rarely or not at all; confirm in Settings > Background App Refresh
- [ ] Xiaomi/Oppo/Samsung battery-saver: delay behaviour and the in-app guidance
- [ ] Timezone change (conversion is unit-tested; re-planned when the app is resumed; with the app closed, at the next background refresh); change notification time in Settings -> reschedules
- [ ] TalkBack pass; 200% font size; dark mode (tests cover overflow, tap targets and contrast for both; a person still needs to look)
- [ ] Delete my data clears profile and cached bundles
- [ ] iOS (after flavors/signing exist): permission, delivery, TTS voice

## Feedback to collect
Is the Panchang accurate for your city/day? Is the Marathi natural? Is the
notification time reliable? Is the voice summary too long?

## Festival calendar (M14)
- Open the calendar from Home: festival days are filled, observances outlined; the list below matches the grid.
- Compare festival dates for the current year with a trusted Marathi panchang (esp. Holi, Dussehra, Diwali days, Raksha Bandhan, Sankranti) and report differences.
- Turn on Settings → Festival reminders; the evening before a festival (20:00) a reminder should arrive; tapping it opens that month.
- Airplane mode: a month already opened still shows.

## Home-screen widget (M15, Android)
- Long-press the home screen → Widgets → Bhakti → add it. It should show today's tithi (festival first on a festival day), the rashi headline and "Next: <festival>, <date>". Tap opens the app.
- Leave the phone overnight: after ~00:01 the widget should show the new date's entry without opening the app. Note on phones with aggressive battery saving whether it flips late.
- Turn notifications off in system settings, open the app once: the widget should still update.
- Airplane mode for a few days after opening the app online: the widget keeps working for the downloaded 14 days, then shows "Open Bhakti".
- Settings → Delete my data: the widget should go blank/"Open Bhakti".
