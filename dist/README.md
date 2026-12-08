# Built APKs

No APK is kept in git any more. The one that used to live here was an old dev build (from before
the spoken-reminder, offline and settings work) and would only have misled testers. The current
staging build is sent to you in chat, and CI builds are the source of truth.

- **Build one yourself:** `scripts/build-apk.sh staging` (needs the Android SDK, see the script header).
  `--publish` copies the result here with a checksum; those files are git-ignored.
- **Signing:** local and chat builds use the Android debug key, fine for your own phone, not for Google
  Play. Real releases come from `.github/workflows/release.yml` with your upload key.
- **Install:** copy to the phone and open it (allow "install unknown apps"), or `adb install -r <file>`.
- **Verify a download:** `sha256sum -c <file>.sha256`.

First-run test script: `docs/DEVICE_TEST.md`.
