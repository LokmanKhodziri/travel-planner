#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
set -a
source keystore/signing.env
set +a
./gradlew :app:bundleRelease
echo "AAB: app/build/outputs/bundle/release/app-release.aab"
