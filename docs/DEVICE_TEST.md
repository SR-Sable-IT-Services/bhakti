# First run on a real phone (about 30 minutes)

Nothing in the app has been run on a device yet; this is the shortest path to find out what
works. Record results in the table at the end and send it back, with `adb logcat` output for
anything that fails. Deeper checks live in `docs/BETA.md`.

## 1. Start the backend on your computer
```bash
cd backend/spring && ./run-dev.sh
```
It prints your computer's addresses. The dev profile approves template forecasts automatically,
so every day has content (the real review flow is a separate test, section 6).

On the phone's **browser** (same Wi-Fi) open `http://<computer IP>:8787/healthz`. You should see
`{"status":"ok"}`. If not, fix this first: firewall, different Wi-Fi, guest-network isolation.

## 2. Install the dev APK
`dist/bhakti-dev-1.0.0+1-arm64.apk` (see `dist/README.md`; check the `.sha256`). It is the
"Bhakti Dev" app, signed with the debug key.
```bash
adb install -r dist/bhakti-dev-1.0.0+1-arm64.apk
```
Open it, then **Settings -> Server address (test builds only)** and enter
`http://<computer IP>:8787`.

## 3. Smoke test
| # | Do | Expect |
|---|----|--------|
| 1 | Onboarding: pick Marathi, enter name, pick rashi (or birth details), city Pune | Reaches Home; no crash |
| 2 | Home / Your Day | Today's tithi, nakshatra, Rahukaal; a rashi headline; Dinvishesh items |
| 3 | Switch language to English in Settings | All text switches; no leftover Marathi/English mix |
| 4 | Calendar (from Home) | Month grid with festival days filled; tapping a day lists them |
| 5 | Notification: allow permission, set the time 2 minutes ahead, lock the phone | Notification arrives with tithi (or festival) in the title; tapping opens Your Day and speaks |
| 6 | Voice: phone with no Marathi voice | Message offering phone settings, not silence |
| 7 | Widget: long-press home -> Widgets -> Bhakti | Shows tithi, headline, "Next: ..."; tap opens app |
| 8 | Airplane mode, reopen the app | Cached days still show |
| 9 | Reboot the phone, wait for the set time | Notification still arrives |
| 10 | Settings -> Delete my data | Back to onboarding; widget shows "Open Bhakti" |

## 4. Over the next two days
- Leave the app closed; Settings should later show a recent "Last background update".
- After midnight the widget should show the new date without opening the app.
- Note any notification that arrives late and the phone make/battery-saver settings.

## 5. Useful adb commands
```bash
adb logcat -s flutter AndroidRuntime            # app output and crashes
adb shell dumpsys notification | grep -A3 com.sablesit.bhakti.dev
adb shell dumpsys alarm | grep -B2 -A6 com.sablesit.bhakti.dev
adb shell pm clear com.sablesit.bhakti.dev      # reset the app (also clears the server address)
```

## 6. Review-flow test (optional, 10 minutes)
Run the backend in strict mode and approve content from the review page:
```bash
cd backend/spring && REVIEW_TOKEN=<12+ chars> \
  SPRING_DATASOURCE_URL='jdbc:h2:mem:review;MODE=PostgreSQL;DB_CLOSE_DELAY=-1' ./gradlew bootRun
```
(The in-memory database matters: the dev run above already stored auto-approved forecasts in
`backend/spring/data`, which would make every rashi look approved.) On the phone, use Settings
to clear the app's cached days first (Delete my data, or `pm clear`).
Open `http://<computer IP>:8787/admin`, draft today, approve one rashi. On the phone: that
rashi shows its forecast, every other rashi shows Panchang without a forecast card (correct:
unreviewed content is never shown).

## Results
| # | Pass / fail | Phone model, Android version | Notes |
|---|-------------|------------------------------|-------|
| 1 | | | |
