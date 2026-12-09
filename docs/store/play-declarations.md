# Google Play forms: answers and risks

Written from the app as of M57. Nothing here has been submitted or reviewed by Google; Play policy
changes, so re-read the live forms before answering. Package: `com.sablesit.bhakti`.

## 1. Permissions the app declares (`app/android/app/src/main/AndroidManifest.xml`)
| Permission | Why | Play form needed? |
|---|---|---|
| `INTERNET` | Fetch the day's Panchang and forecast | No |
| `POST_NOTIFICATIONS` | Morning notification (asked in onboarding, with an explanation) | No (runtime prompt) |
| `RECEIVE_BOOT_COMPLETED` | Re-plan the morning notification after a reboot (flutter_local_notifications) | No |
| `WAKE_LOCK` | Let the notification wake the screen at the chosen time | No |
| `SCHEDULE_EXACT_ALARM` | Fire the morning notification at the exact minute the user picked | **Yes, declaration** |
| `USE_FULL_SCREEN_INTENT` | Open the app over the lock screen so the spoken summary starts without a tap | **Dev/staging only.** Removed from prod (section 3) |

## 2. Exact alarms (`SCHEDULE_EXACT_ALARM`)
- Since Android 14 it is **off by default** for new installs; the user grants "Alarms & reminders"
  in system settings. The app handles "not granted": it falls back to inexact scheduling (a few
  minutes' drift) and Settings shows "Allow exact time", which opens that system screen.
- Play restricts this permission to apps whose **core function** is an alarm, timer or calendar
  reminder. Suggested wording for the declaration:
  > Bhakti is a daily Panchang and reminder app. The user chooses a time (for example 6:30) and
  > receives a notification with the day's tithi, festivals and forecast at that time. The time is
  > user-set and recurring each day, like an alarm clock; a delay of several minutes defeats its
  > purpose (it is meant to be the first thing read in the morning, before Rahu Kaal and auspicious
  > periods that depend on the clock).
- Risk: medium. Reviewers may decide a "morning update" is not alarm/calendar. If refused, remove
  the permission; the app keeps working with inexact scheduling.

## 3. Full-screen intent (`USE_FULL_SCREEN_INTENT`)
- Since Android 14 Google Play **revokes it by default for apps that are not calling or alarm
  apps**, and the user may also turn it off. A morning-update app is not a calling or alarm app, so
  expect a refusal.
- **Decision implemented in M59:** the **prod** build does not request it. `config/prod.json` sets
  `FULL_SCREEN_REMINDER=false` and `app/android/app/src/prod/AndroidManifest.xml` removes the
  permission (checked in the built APK with `aapt2 dump permissions`). The reminder is then a
  loud alarm-style notification; **tapping it starts the voice**. Dev and staging keep full-screen,
  so you can still test the hands-free behaviour on your phone.
- To bring it back for prod: delete the line in `src/prod/AndroidManifest.xml`, set
  `"FULL_SCREEN_REMINDER": "true"` in `config/prod.json`, and answer the Play declaration with:
  > A user-scheduled daily reminder that reads the day's summary aloud at the chosen time, shown
  > full-screen over the lock screen like an alarm.

## 4. Data safety (as of no analytics, no accounts)
| Question | Answer |
|---|---|
| Does the app collect or share user data? | **Collects** approximate location only in the sense that the user picks a **city**, sent with each request. Not shared with third parties. |
| Data type | Location → approximate location (city name chosen by the user) |
| Required or optional | Required for the day's Panchang times (the user must pick a city); can be changed any time |
| Purpose | App functionality |
| Encrypted in transit | Yes (HTTPS) |
| Can users request deletion | Yes: Settings → Delete my data wipes everything on the phone; the server stores no per-user data (it sees the IP in request logs for the retention period in the privacy policy) |
| Personal info (name, birth date) | **Not collected**: stays on the phone only |
| Analytics/crash data | None while Firebase is off. If you turn it on later: crash logs and app interactions, optional (consent), not linked to identity; update the privacy policy and this form first |

## 5. Other app-content answers
- Privacy policy URL: `https://products.quantum-stack.com/privacy` (set the three
  `BHAKTI_PRIVACY_*` values first; it is 404 until then).
- Ads: none. Target audience: 13+ (policy says not directed at children under 13). News app: no.
- Content rating: questionnaire answers "no" to violence, sexual content, gambling, user-generated
  content; astrology/horoscope content is not a separate category, but the listing and app say it is
  for cultural and entertainment purposes.
- Health/financial claims: the forecast mentions health and money in general terms, with a
  disclaimer (not advice). Do not add medical or investment promises.
- AI-generated content: Play may ask. Answer honestly: forecast text can be drafted by an AI model
  and is reviewed and approved by a person before it is shown (the admin approval flow).
- Foreground services (M106): the app now starts one, `SpeakService`, type `mediaPlayback`, only
  from the morning alarm (or the first unlock of the morning) to read the user's own morning update
  aloud for under a minute, with a visible notification, then it stops. Play's foreground-service
  form: declare "Media playback", purpose "speaks the daily Panchang summary the user scheduled".
  Only offered when the user picks a voice mode in Settings; the default is tap-to-play.
  Evidence for review: a short screen recording of the Settings choice and the spoken update.
- Advertising ID: the Firebase libraries add `AD_ID` and two ad-services permissions; M59 removes
  them in the main manifest (no ads, no attribution), so the Advertising ID answer is **No**.
- Other library permissions in the APK: `ACCESS_NETWORK_STATE`, `VIBRATE`, an install-referrer
  permission and an internal receiver permission: none need a declaration.
- Background location, SMS, call log, accessibility: none used.

## 6. What to do before the first upload
- [ ] Confirm the prod build asks for no full-screen permission (`aapt2 dump permissions app-prod-release.apk`).
- [ ] Publish `/privacy` and test the link on a phone.
- [ ] Test the exact-alarm flow on Android 13 and 14+ phones (nothing is verified on a device yet).
- [ ] Fill the Data safety form from section 4 and re-read it against the live app.
