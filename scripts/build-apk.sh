#!/usr/bin/env bash
# Builds an installable Android APK.
#   scripts/build-apk.sh [dev|staging|prod] [--publish]
# Needs: Flutter on PATH, JDK 17+, Android SDK (ANDROID_HOME) with platform 37,
# build-tools 36 and platform-tools:
#   sdkmanager "platforms;android-37.0" "build-tools;36.0.0" "platform-tools"
# Without android/key.properties (or BHAKTI_* env vars) the release build is
# signed with the debug key: fine for testing, NOT for the Play Store.
# --publish copies the APK to dist/ (committed) with a checksum.
set -euo pipefail
FLAVOR="${1:-dev}"
cd "$(dirname "$0")/../app"

: "${ANDROID_HOME:?set ANDROID_HOME to your Android SDK}"
flutter pub get
flutter build apk --release --flavor "$FLAVOR" --target-platform android-arm64 \
  --dart-define-from-file="config/$FLAVOR.json"

APK="build/app/outputs/flutter-apk/app-$FLAVOR-release.apk"
VERSION="$(grep '^version:' pubspec.yaml | awk '{print $2}')"
echo "Built $APK ($VERSION)"

if [[ "${2:-}" == "--publish" ]]; then
  OUT="../dist/bhakti-$FLAVOR-$VERSION-arm64.apk"
  cp "$APK" "$OUT"
  (cd ../dist && sha256sum "$(basename "$OUT")" > "$(basename "$OUT").sha256")
  echo "Copied to $OUT"
fi
