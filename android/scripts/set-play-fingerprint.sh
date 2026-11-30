#!/usr/bin/env bash
set -euo pipefail
FPR="${1:-}"
if [ -z "$FPR" ]; then
  echo "Usage: $0 <SHA-256 fingerprint from Play Console → App integrity>"
  exit 1
fi

cd "$(dirname "$0")/../.."
python3 - "$FPR" <<'PY'
import json
import sys
from pathlib import Path

fingerprint = sys.argv[1].strip().upper()
path = Path("travel-planner-web/public/assetlinks.json")
data = json.loads(path.read_text()) if path.exists() else []

if not data:
    data = [{
        "relation": ["delegate_permission/common.handle_all_urls"],
        "target": {
            "namespace": "android_app",
            "package_name": "app.musafirgo.twa",
            "sha256_cert_fingerprints": [],
        },
    }]

target = data[0]["target"]
fingerprints = target.setdefault("sha256_cert_fingerprints", [])
if fingerprint not in fingerprints:
    fingerprints.append(fingerprint)

path.write_text(json.dumps(data, indent=2) + "\n")
print("Fingerprints now:")
for value in fingerprints:
    print(" ", value)
PY

echo
echo "Next: commit + deploy travel-planner-web, then verify:"
echo "  curl -s https://musafirgo.vercel.app/.well-known/assetlinks.json"
