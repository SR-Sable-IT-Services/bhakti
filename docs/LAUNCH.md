# Launch checklist

**Run `scripts/preflight.sh https://products.quantum-stack.com path/to/app-prod-release.apk` first and after every change below.** It checks the app config, the prod manifest and APK permissions, the version, signing and the live server, and prints what still blocks launch (FAIL) or needs a decision (WARN).

Everything here is something only you can do (accounts, legal, real devices).
The code side is done; tick these off in order.

## 1. Identity and legal
- [ ] Decide the operator name and a support email.
- [ ] Publish the privacy page. **On your VPS backend (the setup you chose):** set
      `BHAKTI_PRIVACY_OPERATOR`, `BHAKTI_PRIVACY_EMAIL`, `BHAKTI_PRIVACY_LOG_DAYS` (and optionally
      `bhakti.privacy.date`) in `config/application.properties`, restart, and open
      `https://products.quantum-stack.com/privacy`. Until all three are set it answers 404, so a
      draft never goes out. Set `PRIVACY_POLICY_URL` in `app/config/*.json` only after it opens.
      (Firebase Hosting alternative: from `backend/firebase`, run
      `PRIVACY_OPERATOR="…" PRIVACY_EMAIL=… PRIVACY_LOG_DAYS=30 node scripts/build-privacy.mjs`
      then deploy Hosting. The script refuses to build with a blank value.
      URL will be `https://<project>.web.app/privacy/`.)
- [ ] Put that URL and the email in `app/config/prod.json` as
      `PRIVACY_POLICY_URL` and `SUPPORT_EMAIL` (About screen shows the rows
      only when set). Same for staging if you want to test.
- [ ] Have the policy text reviewed (it is a template, not legal advice).
      `docs/PRIVACY.md` is the plain-text draft; the HTML template is the
      published source of truth. Keep them in step.
- [ ] If you turn telemetry on in prod, the policy already describes it
      (opt-in, fixed events, no personal data). Update the Play Data safety
      form and the App Store privacy answers to match (see below).

## 2. Artwork
- [ ] Replace the placeholder icon: edit `design/make_icons.py` (or swap in
      your artwork and keep the sizes), run `python3 design/make_icons.py`.
      It rewrites Android legacy + adaptive icons, the iOS AppIcon set and
      `design/feature-graphic-1024x500.png`.
- [ ] Screenshots, 4–8 per language (Marathi first), from a real device or
      emulator: onboarding, home with Panchang, rashi forecast, Dinvishesh,
      Settings. Take them from the **staging** build with approved content.
- [ ] Check the icon on a real home screen (round, squircle, themed icon).

## 3. Store forms
Google Play
- [ ] App content: privacy policy URL, ads = none, target audience 13+,
      news app = no, content rating questionnaire (Everyone).
- [ ] Data safety: data sent off device = approximate location (the city the
      user picks), shared with no one, encrypted in transit, deletable by the
      user on device. If telemetry is on: add crash logs and app interactions
      (optional, not linked to identity).
- [ ] Declare the permissions the app uses (`SCHEDULE_EXACT_ALARM` and `POST_NOTIFICATIONS`; the
      prod build no longer asks for `USE_FULL_SCREEN_INTENT`): see `docs/store/play-declarations.md`
      for the wording and risks.
- [ ] Internal testing track first (release workflow does this), then closed
      testing with real people for the required period before production.

App Store
- [ ] Create the app in App Store Connect (bundle `com.sablesit.bhakti`).
- [ ] Privacy nutrition label: Coarse Location → not collected (the city is a
      user choice, not device location). Diagnostics/Usage only if telemetry on.
- [ ] Notification wording in review notes: local notifications only.
- [ ] TestFlight first (release workflow does this).

## 4. Content readiness
- [ ] Astrologer has reviewed the festival list, Panchang conventions and a
      sample of forecasts; approved content exists for the next 30+ days
      before you ship, and the review routine is someone's daily job.
- [ ] Voice: confirm Marathi device TTS on 3+ phones; if using server audio,
      set `VOICE_AUDIO=on`, check names `mr-IN-Wavenet-A` / `en-IN-Wavenet-A`.

## 5. Device pass (docs/BETA.md has the details)
- [ ] Clean install on Android 10, 13/14 and one low-end phone; iOS if shipping.
- [ ] Notification fires at the chosen time after reboot and after 2 days
      unopened; background update time shows in Settings.
- [ ] Delete my data returns to onboarding and stops notifications.
- [ ] About screen: version, privacy page opens, feedback opens the mail app.
- [ ] 200% font size and dark mode look right in Marathi.

## 6. Ship
- [ ] Bump `version:` in `app/pubspec.yaml` (build number must increase).
- [ ] Tag `vX.Y.Z` → `release.yml` uploads to Play internal / TestFlight.
- [ ] Watch crash reporting (if enabled) and the staging→prod smoke test
      `backend/firebase/functions/scripts/smoke.mjs` for the first week.
