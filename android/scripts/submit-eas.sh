#!/usr/bin/env bash
# Submit the signed AAB to the Play internal track with EAS Submit.
#
# The app is a bare Kotlin-DSL Gradle project. EAS ignores app.json's package
# when it sees android/, then fails to parse android/app/build.gradle.kts, so
# this script stages a small submit-only project in a temp directory.
set -euo pipefail

cd "$(dirname "$0")/../.."
root=$PWD

key="${GOOGLE_SERVICE_ACCOUNT_KEY:-android/play-store/google-service-account.json}"
aab="${1:-android/app/build/outputs/bundle/release/app-release.aab}"
profile="${EAS_PROFILE:-production}"

if [ ! -s "$key" ]; then
  echo "Missing Google Play service account key: $key" >&2
  echo "See PLAY_STORE.md → EAS Submit for the setup steps." >&2
  exit 1
fi

if [ ! -s "$aab" ]; then
  echo "Missing AAB: $aab" >&2
  echo "Run android/scripts/release.sh first." >&2
  exit 1
fi

work=$(mktemp -d "${TMPDIR:-/tmp}/musafir-eas-submit.XXXXXX")
trap 'rm -rf "$work"' EXIT

cp app.json eas.json package.json "$work/"
cp "$aab" "$work/musafir-go.aab"
cp "$key" "$work/google-service-account.json"

echo "Submitting $(basename "$aab") to the Play internal track"
echo "AAB: $(du -h "$aab" | cut -f1) · profile: $profile"
echo

cd "$work"
npx --yes eas-cli submit \
  --platform android \
  --path ./musafir-go.aab \
  --profile "$profile" \
  --non-interactive
