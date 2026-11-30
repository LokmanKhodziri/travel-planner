# Play Store runbook — Musafir-Go

The Android app is a **Trusted Web Activity** for
`https://musafirgo.vercel.app`. Build and signing details live in
[`android/README.md`](./android/README.md).

> **Fill before submitting:** the Play app-signing fingerprint (after the first
> upload). The support email is set to `support@musafirgo.app`. The package
> name `app.musafirgo.twa` is permanent once the first AAB is uploaded.

---

## 1. Store listing

**App name (max 30)**

```text
Musafir-Go — Travel Planner
```

**Short description (max 80)**

```text
Plan a Muslim-friendly trip with prayer times, Halal food and budgets.
```

**Full description**

```text
Musafir-Go is a calm, prayer-aware travel planner for Muslim travellers.

Plan the journey, keep the prayer and find the Halal table — without jumping
between five different apps.

WHAT YOU CAN DO
• Build a day-by-day itinerary with timed stops, travel gaps and drag-to-reorder
• See prayer times on the same timeline as your activities, with nearby mosques
• Find Halal food and mosques around your next stop
• Track a shared trip budget and split expenses between travellers
• Keep a preferred currency and convert each expense at its own historical rate
• Share a view-only itinerary and collect guest suggestions
• Download the map around your stops for offline use
• Plan a trip before you know the dates, keep candidate date windows with target
  fares, and set the real dates when the deal is right
• Import a calendar or paste a flight/hotel confirmation into the planner
• Follow other travellers, share a public profile and get a nudge when someone
  follows you

BUILT FOR THE DAY ITSELF
Open today's plan for the next stop, the next prayer, nearby Halal food, travel
time and what is left to spend. The web app is a PWA and the Android app wraps
it as a full-screen Trusted Web Activity.

PRIVACY
No advertising. No selling personal data. Delete your account and its trips,
expenses, photos and suggestions from Profile → Danger zone.

Musafir-Go is an independent travel planning project. Always verify prayer
times, Halal status, opening hours and travel advisories with official sources.
```

**What's new (1.0.0)**

```text
First release: prayer-aware itineraries, Halal and mosque discovery, shared
budgets, offline maps, and a travelers directory with follow notifications.
```

**Category:** Travel & Local

**Tags:** Travel, Planner, Itinerary, Halal, Muslim travel

**Contact**

| Field | Value |
|---|---|
| Support email | `support@musafirgo.app` |
| Website | `https://musafirgo.vercel.app` |
| Privacy policy | `https://musafirgo.vercel.app/privacy` |

**Graphics**

| Asset | File |
|---|---|
| App icon 512×512 | `android/play-store/icon-512.png` |
| Feature graphic 1024×500 | `android/play-store/feature-graphic.png` |
| Phone screenshots (6 × 1080×1920) | `android/play-store/screenshots/01-dashboard.png` … `06-start-here.png` |

---

## 2. App access

All features require an account, so Play review needs test credentials.

A verified review account is already prepared on production and preloaded with
the sample trip. Credentials are in:

```text
android/play-store/review-account.txt   (gitignored, chmod 600)
```

In Play Console → **App content → App access**, choose “All or some
functionality is restricted” and enter that email/password. Keep the account
alive until review finishes. If you prefer your own account, create one,
open **Explore a sample trip**, and use that instead.

---

## 3. Data safety

Suggested answers; verify against the current build.

| Category | Collected | Shared | Purpose |
|---|---|---|---|
| Name, email, public profile | Yes | No | Account, authentication, discovering and following travelers |
| Photos | Yes (optional) | No | Trip gallery |
| User content (trips, notes, suggestions) | Yes | No | Core planning and sharing |
| Approximate location | Yes (optional, “Near me”) | Yes — places provider | Nearby mosques/Halal food |
| App activity (expenses, budget) | Yes | No | Trip planning |
| Diagnostics (Sentry) | Yes | No | Crash and error monitoring |

- Encrypted in transit: **Yes**
- Users can request deletion: **Yes** — in-app Profile → Danger zone
- Data deletion URL: `https://musafirgo.vercel.app/account-deletion`
- Data deletion contact: `support@musafirgo.app`
- Advertising or tracking: **No**
- Data sold: **No**

---

## 4. Content rating

- Violence, sexuality, language, controlled substances: **No**
- User-generated content: **Yes** — guest suggestions and trip photos
- Public feed: **No** — suggestions are visible to the trip owner only
- Users can interact online: **Yes**
- Location sharing with other users: **No**
- Purchases: **No**
- Ads: **No**

Expected outcome: Everyone / PEGI 3. Complete the questionnaire honestly.

---

## 5. Store settings

- App or game: **App**
- Free or paid: **Free**
- In-app purchases: **No**
- Ads: **No**
- News app: **No**
- COVID-19 contact tracing: **No**
- Government app: **No**
- Financial features: **No** — budgets are personal tracking, not banking
- Health: **No**
- Target audience: **13+**
- Designed for families: **No**

---

## 6. Release checklist

1. **Build the AAB** — run `android/scripts/release.sh` for a signed
   `android/dist/musafir-go-play-<version>-<code>.zip`, or run the **Android
   release** GitHub workflow and download the artifact.
2. **Create the app** in Play Console with package `app.musafirgo.twa`.
3. Complete **App content** (privacy, ads, data safety, content rating, target
   audience, app access).
4. Upload the AAB to **Internal testing** from Play Console, or use **EAS
   Submit** below. Accept **Play App Signing**.
5. Copy the **app signing key SHA-256** from
   **Setup → App integrity → App signing key certificate**.
6. Add it to the web asset links:

   ```bash
   android/scripts/set-play-fingerprint.sh "AA:BB:...:FF"
   ```

   Commit and deploy `travel-planner-web`, then verify:

   ```bash
   curl -s https://musafirgo.vercel.app/.well-known/assetlinks.json
   ```

7. Install the internal-testing build on a real device with Chrome. Confirm it
   opens **without** a browser address bar. If a bar appears, the fingerprint
   does not match.
8. Test login, the sample trip, planner, prayer times, expenses, sharing and the
   offline map.
9. Promote to closed/open testing, then production.

### EAS Submit

`eas.json` submits to the **internal** track. EAS needs a Google Cloud service
account key with **Release to testing tracks** permission:

1. Google Cloud Console → create/select a project and enable the **Google Play
   Android Developer API**.
2. Create a service account, then create and download a **JSON** key. The
   numeric service account ID is not the key; you need the downloaded JSON file.
3. Play Console → **Users and permissions** → invite the service account email
   and grant **Release to testing tracks** (view app information is enough
   otherwise).
4. Save the key as `android/play-store/google-service-account.json` and run
   `chmod 600` on it. It is gitignored.
5. Confirm the app `app.musafirgo.twa` already exists in Play Console. Google
   Play developer identity verification must be complete before you can create
   the app or invite the service account.
6. Build the AAB and submit:

   ```bash
   android/scripts/release.sh
   android/scripts/submit-eas.sh
   ```

The wrapper is a bare Kotlin-DSL Gradle project. EAS Submit does not parse
`android/app/build.gradle.kts`, so the script stages a small submit-only project
in a temp directory and uses `app.json` for the package name. Override the key
with `GOOGLE_SERVICE_ACCOUNT_KEY=...`, or pass another AAB path as the first
argument.

---

## 7. Notes

- The **upload key** is in `android/keystore/` and is gitignored. Back it up.
- The **Play app signing key** is managed by Google; only its fingerprint goes
  into `assetlinks.json`.
- The wrapper is intentionally thin. Web deploys update the app instantly; only
  wrapper/icon/version changes need a new AAB.
- If the TWA cannot verify the domain, it falls back to a Custom Tab with a URL
  bar. Fix the asset links before promoting.
- The app requests no Android runtime permissions. Geolocation is requested by
  the web page when the user taps **Near me**.
