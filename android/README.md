# Musafir-Go Android (Trusted Web Activity)

The Play Store app is a **Trusted Web Activity** around
`https://musafirgo.vercel.app`. There is no duplicate native UI: updates to the
web app ship immediately; the Android wrapper adds the launcher icon, splash
and full-screen app experience.

| Item | Value |
|---|---|
| Package | `app.musafirgo.twa` |
| Version | `1.0.0` (`versionCode 1`) |
| Min / target SDK | 23 / 36 |
| AAB | `app/build/outputs/bundle/release/app-release.aab` |
| APK (sideload) | `app/build/outputs/apk/release/app-release.apk` |

## Build locally

```bash
cd android
set -a; source keystore/signing.env; set +a
export ANDROID_HOME="$HOME/Android/Sdk"
./gradlew :app:bundleRelease :app:assembleRelease
```

Outputs:

```text
android/app/build/outputs/bundle/release/app-release.aab
android/app/build/outputs/apk/release/app-release.apk
```

## Signing key

The upload keystore is at `android/keystore/release.keystore`; the password,
alias and key password are in `android/keystore/signing.env`. **Both files are
gitignored. Back them up before publishing.** If the upload key is lost, Play
Console support must reset it.

For CI, add four repository secrets:

| Secret | Value |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | `base64 -w0 android/keystore/release.keystore` |
| `ANDROID_KEYSTORE_PASSWORD` | from `signing.env` |
| `ANDROID_KEY_ALIAS` | `musafirgo` |
| `ANDROID_KEY_PASSWORD` | from `signing.env` |

Then run the **Android release** workflow (`.github/workflows/android.yml`).
It uploads the signed AAB and APK as artifacts.

## Digital Asset Links

`travel-planner-web/public/assetlinks.json` is served at:

```text
https://musafirgo.vercel.app/.well-known/assetlinks.json
```

The Android app declares the **site** in `asset_statements` (the recommended
form), so Play re-signing never needs a new AAB: the website supplies the
certificate fingerprints.

It currently contains the **upload key** fingerprint, which covers sideloaded
builds. Google Play re-signs the app with the Play **app signing key**, so after
the first upload:

1. Play Console → **Test and release → Setup → App integrity → App signing key certificate**
2. Copy the SHA-256 fingerprint.
3. Run:

```bash
android/scripts/set-play-fingerprint.sh "AA:BB:...:FF"
```

4. Commit and deploy `travel-planner-web`, then verify:

```bash
curl -s https://musafirgo.vercel.app/.well-known/assetlinks.json
```

Without the Play fingerprint the app still works, but opens with a browser
address bar instead of full-screen.

## Versioning

Every Play upload needs a higher `versionCode` in
`android/app/build.gradle.kts`. Keep `versionName` human-readable (`1.0.1`,
`1.1.0`, …).

## Testing

- Install the APK on a device with Chrome:
  `adb install -r android/app/build/outputs/apk/release/app-release.apk`
- Confirm the app opens without a URL bar. If it does not, the web
  `assetlinks.json` and the installed signing certificate do not match.
- Test login, the sample trip, the planner, the offline map and sharing.

## Release kit

One command builds the signed AAB/APK and a zip with everything needed for the
Play Console:

```bash
android/scripts/release.sh
```

## Launch preflight

Read-only checks for the AAB, signing files, support email, review account,
production URLs and Digital Asset Links:

```bash
android/scripts/preflight.sh
```

It exits non-zero on hard blockers such as a missing AAB, keystore or listing
email. Warnings cover items that only exist after the first upload or after the
Google Play service account is created.

## EAS Submit

The Play internal-track submission uses EAS. Add a Google Cloud service account
JSON with **Release to testing tracks** permission at
`android/play-store/google-service-account.json`, then:

```bash
android/scripts/submit-eas.sh
```

The script stages a submit-only temp project because EAS Submit cannot parse
this module's Kotlin DSL `build.gradle.kts`. Setup details are in
[`../PLAY_STORE.md`](../PLAY_STORE.md) → Release checklist → EAS Submit.

Output:

```text
android/dist/musafir-go-play-<versionName>-<versionCode>.zip
```

It contains the AAB, APK, store icon, feature graphic, screenshots, listing copy,
`SHA256SUMS` and a short upload README. The review-account credentials are
deliberately **not** included.

## Store assets

`android/play-store/` contains the 512×512 icon, 1024×500 feature graphic and
five 1080×1920 screenshots. Regenerate them with:

```bash
android/scripts/make-store-graphics.mjs
```

The full Play Console runbook is in [`../PLAY_STORE.md`](../PLAY_STORE.md).
