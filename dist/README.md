# Built APKs

`bhakti-dev-1.0.0+1-arm64.apk` — **dev flavor**, release build, arm64 phones
(almost every Android phone since ~2017). Package `com.sablesit.bhakti.dev`,
shown as "Bhakti Dev", so it installs next to the real app later.

- **Signed with the Android debug key.** Fine for testing on your own phone;
  it cannot be uploaded to Google Play. Real releases come from
  `.github/workflows/release.yml` with your upload key.
- **Backend:** this build talks to `http://10.0.2.2:8787`, which only exists
  inside an Android emulator running `backend/mock/server.mjs` on the host.
  On a physical phone the app opens and onboarding works, but Today's content
  will say it can't load until a build points at a deployed API (set
  `API_BASE_URL` in `app/config/staging.json`, then `scripts/build-apk.sh staging`).
- Install: copy to the phone and open it (allow "install unknown apps"), or
  `adb install -r bhakti-dev-1.0.0+1-arm64.apk`.
- Verify the download: `sha256sum -c bhakti-dev-1.0.0+1-arm64.apk.sha256`.
- Rebuild: `scripts/build-apk.sh dev --publish`. Prefer rebuilding over trusting
  a binary in git: CI builds are the source of truth.
