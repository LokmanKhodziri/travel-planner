#!/usr/bin/env bash
# Check the things that must be true before uploading the Android app to Play.
# Read-only: it never changes the keystore, asset links or store listing.
set -uo pipefail

cd "$(dirname "$0")/../.."

fail=0
ok() { printf '  [ok] %s\n' "$1"; }
warn() { printf '  [!!] %s\n' "$1"; }
bad() { printf '  [xx] %s\n' "$1"; fail=1; }

echo "Musafir-Go Play launch preflight"
echo

echo "Build artifacts"
aab="android/app/build/outputs/bundle/release/app-release.aab"
if [ -s "$aab" ]; then
  ok "signed AAB ($(du -h "$aab" | cut -f1))"
else
  bad "missing $aab — run android/scripts/release.sh"
fi

kit=$(ls -t android/dist/musafir-go-play-*.zip 2>/dev/null | head -1 || true)
if [ -n "$kit" ]; then
  ok "upload kit $(basename "$kit")"
else
  warn "no upload kit in android/dist — run android/scripts/release.sh"
fi

echo
echo "Signing"
if [ -s android/keystore/release.keystore ]; then
  ok "release keystore present"
else
  bad "missing android/keystore/release.keystore"
fi
if [ -s android/keystore/signing.env ]; then
  ok "signing env present"
else
  bad "missing android/keystore/signing.env"
fi
if [ -s android/play-store/google-service-account.json ]; then
  email=$(python3 - android/play-store/google-service-account.json <<'PY'
import json
import sys

try:
    data = json.load(open(sys.argv[1]))
    assert data.get("type") == "service_account"
    print(data.get("client_email", ""))
except Exception:
    print("")
PY
)
  if [ -n "$email" ]; then
    ok "Google Play service account key present ($email)"
  else
    bad "google-service-account.json is not a valid service account key"
  fi
else
  warn "EAS Submit key missing: android/play-store/google-service-account.json"
fi

echo
echo "Store listing"
if grep -q '| Support email | `[^`]*@[^`]*` |' PLAY_STORE.md; then
  ok "support email filled in"
else
  bad "add a real support email to PLAY_STORE.md"
fi

echo
echo "Review access"
if [ -s android/play-store/review-account.txt ]; then
  ok "review account file present"
  perms=$(stat -c '%a' android/play-store/review-account.txt)
  case "$perms" in
    600|400) ok "review account file is private ($perms)" ;;
    *) warn "review account file permissions are $perms (expected 600)" ;;
  esac
  if grep -q '^Public profile:' android/play-store/review-account.txt; then
    ok "public profile link recorded"
  fi
else
  bad "missing android/play-store/review-account.txt"
fi

echo
echo "Production URLs"
for path in "/" "/privacy" "/account-deletion" "/.well-known/assetlinks.json"; do
  code=$(curl -s -o /dev/null --max-time 20 -w '%{http_code}' "https://musafirgo.vercel.app${path}" || true)
  if [ "$code" = "200" ]; then
    ok "https://musafirgo.vercel.app${path} ($code)"
  else
    bad "https://musafirgo.vercel.app${path} returned ${code:-no response}"
  fi
done

echo
echo "Digital Asset Links"
if grep -q '"namespace":"web"' android/app/src/main/res/values/strings.xml &&
   grep -q '"site":"https://musafirgo.vercel.app"' android/app/src/main/res/values/strings.xml; then
  ok "app asset statements point to the production site"
else
  bad "app asset statements must use the web namespace and production site"
fi

if python3 - <<'PY'
import json
import urllib.request

upload = "22:46:E6:44:7E:59:AD:A3:F3:B7:83:74:F6:20:E3:16:3B:31:EB:C5:0A:70:FC:98:C9:39:4E:E0:11:21:84:20"
with urllib.request.urlopen(
    "https://musafirgo.vercel.app/.well-known/assetlinks.json", timeout=20
) as response:
    data = json.load(response)

target = data[0]["target"]
assert target["package_name"] == "app.musafirgo.twa", target["package_name"]
fingerprints = {value.upper() for value in target["sha256_cert_fingerprints"]}
assert upload in fingerprints, "upload fingerprint missing"
print("  [ok] package name and upload fingerprint")
if len(fingerprints) > 1:
    print("  [ok] Play app-signing fingerprint published")
else:
    print("  [!!] only the upload key is published; add the Play app-signing")
    print("       SHA-256 after the first upload:")
    print("       android/scripts/set-play-fingerprint.sh \"<Play SHA-256>\"")
PY
then
  :
else
  bad "asset links validation failed"
fi

echo
if [ "$fail" -ne 0 ]; then
  echo "Not ready. Fix the [xx] items above."
  exit 1
fi

echo "Preflight passed. The [!!] items still need a human before review."
