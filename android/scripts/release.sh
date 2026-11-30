#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

set -a
source keystore/signing.env
set +a

VERSION_CODE=$(grep -E 'versionCode = ' app/build.gradle.kts | head -1 | grep -oE '[0-9]+')
VERSION_NAME=$(grep -E 'versionName = ' app/build.gradle.kts | head -1 | sed -E 's/.*"([^"]+)".*/\1/')
STAGE="dist/musafir-go-play-${VERSION_NAME}-${VERSION_CODE}"

echo "Building Musafir-Go ${VERSION_NAME} (${VERSION_CODE})…"
./gradlew :app:bundleRelease :app:assembleRelease

rm -rf "$STAGE"
mkdir -p "$STAGE/screenshots"
cp app/build/outputs/bundle/release/app-release.aab "$STAGE/"
cp app/build/outputs/apk/release/app-release.apk "$STAGE/"
cp play-store/icon-512.png "$STAGE/"
cp play-store/feature-graphic.png "$STAGE/"
cp play-store/screenshots/*.png "$STAGE/screenshots/"
cp ../PLAY_STORE.md "$STAGE/"
cp README.md "$STAGE/ANDROID_README.md"

FINGERPRINT=$(keytool -list -v -keystore keystore/release.keystore -alias "$ANDROID_KEY_ALIAS" -storepass "$ANDROID_KEYSTORE_PASSWORD" 2>/dev/null | awk '/SHA256:/{print $2; exit}')

cat > "$STAGE/README.txt" <<TXT
Musafir-Go Android release kit
==============================

Version: ${VERSION_NAME} (versionCode ${VERSION_CODE})
Package: app.musafirgo.twa
Upload key SHA-256: ${FINGERPRINT}

Upload app-release.aab to Play Console (Internal testing first).
Use app-release.apk for a local device check.

After Play re-signs the app, add the Play app signing SHA-256:
  android/scripts/set-play-fingerprint.sh "AA:BB:..."
Then deploy travel-planner-web.

Review account credentials are in android/play-store/review-account.txt
and are intentionally not included in this zip.
TXT

(cd "$STAGE" && sha256sum app-release.aab app-release.apk > SHA256SUMS)

(cd dist && zip -qr "musafir-go-play-${VERSION_NAME}-${VERSION_CODE}.zip" "musafir-go-play-${VERSION_NAME}-${VERSION_CODE}")

echo
echo "Kit: android/dist/musafir-go-play-${VERSION_NAME}-${VERSION_CODE}.zip"
echo "AAB: $STAGE/app-release.aab"
echo
echo "Upload-key SHA-256: ${FINGERPRINT}"
echo "After Play upload, add the Play app signing fingerprint:"
echo "  android/scripts/set-play-fingerprint.sh \"<Play SHA-256>\""
