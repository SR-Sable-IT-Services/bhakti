# First run on a real phone (about 30 minutes)

Nothing in the app has been run on a device yet; this is the shortest path to find out what
works. Record results in the table at the end and send it back, with `adb logcat` output for
anything that fails. Deeper checks live in `docs/BETA.md`.

## 1. Check the backend
The staging app talks to your VPS (`https://products.quantum-stack.com`). On the phone's **browser**
open `https://products.quantum-stack.com/healthz`. You should see `{"status":"ok"}`. If not, fix this
first (`deploy/dev-run.sh status` and `deploy/verify.sh` on the server).

The server only shows approved forecasts. Until you approve some in `/admin` (section 6), a day shows
the Panchang with "no forecast yet", which is correct. Running the backend on your own computer
instead (`cd backend/spring && ./run-dev.sh`, dev profile auto-approves) works too: enter its address
under **Settings -> Server address** (dev builds only).

## 2. Install the staging APK
`bhakti-staging.apk` (the latest build sent in chat; app name "Bhakti", package
`com.sablesit.bhakti.staging`). Allow "install unknown apps" for the app you open it from.
```bash
adb install -r bhakti-staging.apk      # or open the file on the phone
```

## 3. Smoke test
| # | Do | Expect |
|---|----|--------|
| 1 | Onboarding: pick Marathi, enter name, pick rashi (or birth details), city Pune. On step 2 press the system back button | Back goes to step 1, the app does not close; finishing reaches Home with no crash |
| 2 | Home / Your Day | Today's tithi, nakshatra, Rahukaal; Dinvishesh items; a rashi headline once approved |
| 3 | Switch language to English in Settings | All text switches; no leftover Marathi/English mix |
| 4 | Calendar (from Home) | Month grid; festivals have a celebration icon, vrats a leaf icon; tapping a day lists them |
| 4d | Settings, "Family and friends", Add a person | Add two people with different rashis; Home then shows chips (Me, names): tap one to read that rashi, the Listen greeting uses their name; removing a person in Settings removes the chip; "Delete my data" removes them too |
| 4c | Home, clock icon (Muhurat finder) | Pick New venture / Vehicle / New home / Start study: favourable days of the next 30 listed, tap one for reasons, a good time and the times to avoid; the disclaimer is at the bottom; the switch shows all days. Compare two or three days with your own panchang |
| 4b | Settings, "Vrat reminders" on | An evening notification (20:00) the day before Ekadashi, Sankashti, Pradosh, Amavasya or Purnima; "Festival reminders" stays a separate switch; a day with both gives one notification. Check the first one with the next vrat date (Calendar shows them) |
| 5 | Settings -> "Send a test notification" with the phone **locked** | Notification arrives; tapping opens Your Day and speaks. Note the phone model and what appeared |
| 6 | Set the reminder time 2 minutes ahead (allow "Alarms & reminders" when asked), lock the phone | Arrives at the chosen minute, voice starts |
| 7 | Voice: phone with no Marathi voice | Message offering phone settings, not silence |
| 8 | Widget: long-press home -> Widgets -> Bhakti | Tithi and headline, no empty gaps; tap opens app |
| 9 | Settings -> Text size -> Extra large; then Appearance -> Dark and Light | Everything gets bigger and nothing is cut off; the theme switches at once |
| 10 | Open Today and the Calendar and Week screens once, then airplane mode, pull down on Today | Cached content stays; "You are offline. Showing information saved on ..." appears (day, week and calendar) |
| 11 | Day screen: Share this day | Share sheet opens with the day as plain text |
| 12 | Reboot the phone, wait for the set time | Notification still arrives |
| 13 | Settings -> Delete my data | Back to onboarding; widget shows "Open Bhakti" |

## 4. Over the next two days
- Leave the app closed; Settings should later show a recent "Last background update".
- After midnight the widget should show the new date without opening the app.
- Note any notification that arrives late and the phone make/battery-saver settings.

### 4e. Voice modes (M106, nothing verified on a device yet)
Settings, "Morning voice": try each mode with the morning time set 2 minutes ahead.
1. **Tap** (default): notification only; speaks after tapping, as before.
2. **At the set time**: lock the phone, wait. It should speak by itself, with a notification. Also try
   with the screen on, and after a reboot (alarm re-armed). Needs a Marathi voice installed
   (Settings, System, Text-to-speech); with none, it should fall back to the notification.
3. **On first unlock**: after the set time, unlock the phone. It should speak once, then not again
   that day. Unlocking before the set time should not speak.
Also check: battery optimisation "Unrestricted" vs "Optimised" (does it still fire?), Android 12+
exact-alarm permission denied (drift, but still speaks?), volume low/silent/Do-not-disturb, a call
in progress, and that tapping the spoken notification opens the app.

## 5. Useful adb commands
```bash
adb logcat -s flutter AndroidRuntime            # app output and crashes
adb shell dumpsys notification | grep -A3 com.sablesit.bhakti.staging
adb shell dumpsys alarm | grep -B2 -A6 com.sablesit.bhakti.staging
adb shell pm clear com.sablesit.bhakti.staging  # reset the app
```

## 6. Review-flow test (10 minutes)
The server must have `bhakti.admin.reviewers=Name=<token of 12+ characters>` set (see `deploy/config/application.properties.example`).
Open `https://products.quantum-stack.com/admin` (phone or computer), sign in with your token,
and under Review draft today and approve one rashi. On the phone, pull down on Today for that
rashi: its forecast appears; every other rashi shows the Panchang with "no forecast yet" (correct:
unreviewed content is never shown). Take it down again from Browse and pull down again: the
forecast disappears.

## Results
| # | Pass / fail | Phone model, Android version | Notes |
|---|-------------|------------------------------|-------|
| 1 | | | |
| 2 | | | |
| 3 | | | |
| 4 | | | |
| 5 | | | |
| 6 | | | |
| 7 | | | |
| 8 | | | |
| 9 | | | |
| 10 | | | |
| 11 | | | |
| 12 | | | |
| 13 | | | |
