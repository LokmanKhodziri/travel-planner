# Musafir-Go improvement plan

Status key: **Done** · **In progress** · **Not started**

Update this file whenever an item is started or finished. Implement **one numbered item at a time**, in order.

---

## Already completed (current product)

These are in the app today and are not part of the improvement backlog.

| Area | What exists |
|---|---|
| Stack | Next.js 16 web app + Express API + Prisma 7 + PostgreSQL |
| Auth | Email/password signup & login, Google/GitHub OAuth, JWT cookie, logout |
| Trips | CRUD trips, saved locations, drag-and-drop order |
| Planner | Timed activities, recommendations, travel-time estimates |
| Money | Expenses by category, trip budget (JSON category limits) |
| Muslim features | Prayer times (Aladhan), nearby mosques & Halal (Google Places) |
| Media / maps | Neon Object Storage trip images, Google Maps tab, 3D globe |
| Admin | Summary, users, trips, locations, live nearby admin views |
| Health | `GET /health` returns `{ ok: true }` |
| Local DX | Turbopack root pinned in `next.config.ts` so the extra home-folder lockfile warning is silenced |

---

## Improvement backlog

### 1. Session rewrite — access JWT + hashed refresh token

**Status:** Done (schema pushed; restart API and sign in again)

**Why:** JWT lasts 7 days but the DB session is a sliding 10 minutes. Every authenticated request does `session.findUnique` + `session.update`. Users get logged out while planning, and the API writes to Postgres on every click.

**Do:**

- Access token: short-lived JWT (30 minutes). `requireAuth` verifies the JWT and loads the user; it does **not** update `Session`
- Refresh token: random opaque value, stored **hashed** in `Session.refreshTokenHash`, 7-day lifetime, rotated on `POST /auth/refresh`
- Logout revokes the refresh session (`POST /auth/logout` with `{ refreshToken }`)
- Frontend stores `jwt` (30 min) and `refresh` (7 days), retries once on 401
- Next.js middleware refreshes an expired access token on navigation
- Admin settings show access-token minutes and refresh-token days

**Done when:** Login/OAuth/logout still work; opening trips no longer extends a 10-minute DB session; `requireAuth` does not write to `Session`.

---

### 2. Cache Google Places, Distance Matrix, and Aladhan

**Status:** Done

**Why:** Discover / nearby / travel times / prayer times call third parties live. `findNearbyActivities` can fire 8–12 Google requests per click. Quota and latency will fail before CPU does.

**Do:**

- In-memory LRU cache (800 entries) with TTL and in-flight coalescing so parallel requests share one Google/Aladhan call
- Keys: rounded lat/lng + type/radius (places), date + method (prayer), origin/dest/mode (travel), normalized input (autocomplete/geocode)
- TTLs: places 12h, prayer 1 day, travel 3h, autocomplete 15 min, geocode 24h
- `fetchWithTimeout` (8s) on all Google/Aladhan/geocode HTTP calls so a hung provider cannot stall Express
- Failures are not cached; empty `ZERO_RESULTS` lists are

---

### 3. Rate-limit expensive routes

**Status:** Done

**Why:** One user (or a load test) can burn the Google bill and starve everyone else.

**Do:**

- Per-user in-memory limiter (after auth) on `/nearby/*`, `/activity-recommendations`, `/travel-times`, admin nearby pages: **30/min**
- Place autocomplete `/places/search`: **60/min**
- `/api/trips` and `/api/auth/me` are not limited
- 429 response includes `Retry-After` and `X-RateLimit-*` headers

---

### 4. Data-model hardening

**Status:** Done

**Done:** money uses `Decimal(12,2)` and key indexes are in place. `TripMember
(tripId, userId, role)` now exists and every existing trip was backfilled with
its creator as `OWNER`; trip routes check membership instead of `Trip.userId`.
`TripBudget.categoryBudgets` stays as validated JSON (the plan's stated
alternative), and the unused `VerificationToken` model was dropped in favour of
`EmailVerificationToken`.

**Why:** Schema choices that will hurt as soon as you add sharing, reporting, or real money.

**Do:**

- Store money as integer cents (or `Decimal`), not `Float`
- Add indexes: `Trip.userId`, `ItineraryActivity (tripId, startTime)`, `Location (tripId, order)`, `Session.userId`, `Session.expires`
- Introduce `TripMember (tripId, userId, role)` instead of trips being 1:1 with a user
- Replace unstructured `TripBudget.categoryBudgets` JSON with a `BudgetLine` table (or keep JSON but validate it)
- Implement email verification using existing `VerificationToken`, or drop the unused model

---

### 5. Production-shaped API

**Status:** Done

**Done:** structured logs and `requestId`, database-backed health checks, Zod
request validation, paginated admin lists (`page`/`limit`, capped at 100), and a
bounded Postgres pool via `DATABASE_POOL_MAX`. Use Neon's pooled connection
string in production.

**Do:**

- Structured logs + `requestId`
- Health check that pings **Postgres**, not only `{ ok: true }`
- Pagination on admin lists and large trip/activity lists
- Request validation with Zod
- Neon **pooled** connection string + Prisma/`pg` pool limit

---

### 6. Trip sharing with roles

**Status:** Done

**Done:** Owners can add an existing account by email as `EDITOR` or `VIEWER`,
change roles, and remove people. Members can leave. Every trip, location,
activity, budget and expense route checks the membership role: owners manage,
editors edit, viewers read. The trip header and tabs hide actions a role cannot
use, and the Locations list is read-only for viewers.

---

### 7. Optimistic locking on the planner

**Status:** Done

**Done:** `ItineraryActivity` has a `version` column. PATCH uses compare-and-swap,
bumps the version on success, and returns `409` with the current row for stale or
racing writes. The planner sends the version on every update and reloads with a
clear notice when another editor got there first.

---

### 8. Background jobs for slow enrichment

**Status:** Done

**Done:** A Postgres-backed `EnrichmentJob` table is claimed with
`FOR UPDATE SKIP LOCKED` by an in-process worker. Jobs retry with exponential
backoff and clean up after 7 days. Activity recommendations are the first
consumer: `POST /api/trips/:tripId/enrichment/recommendations` returns `202`
with a job id, and `GET /api/jobs/:jobId` is polled by the planner.

---

### 9. Split trip-page reads

**Status:** Done

**Done:** `GET /api/trips/:id/shell` returns metadata, locations, role and
counts only. The web trip page uses it for first paint and loads activities
client-side; expenses, prayer and nearby already load per tab. The full trip
endpoint remains for existing consumers. The shell also stops exposing
`shareToken` to editors and viewers.

---

### 10. Offline / PWA itinerary

**Status:** Done

**Done:** Activity and expense creates, updates and deletes queue in
localStorage while offline, appear immediately, and replay on reconnect.
Creates carry an idempotent client id, planner updates use the optimistic-lock
version, and conflicts reload the latest data. The PWA banner shows pending,
syncing and error states with a manual Sync action.

---

## Out of scope (do not do yet)

- Microservices, Kafka, Kubernetes, event sourcing
- Load-testing Google Places or Aladhan
- Splitting auth / maps / prayer into separate deploys

---

## Implementation log

| Date | Item | Result |
|---|---|---|
| 2026-08-28 | Plan written | Backlog created from system-design review |
| 2026-08-28 | 1. Session rewrite | Schema pushed. Access JWT 30m + hashed refresh 7d. Sign in again after API restart. |
| 2026-08-28 | 2. External API cache | In-memory LRU + 8s timeouts on Places, Distance Matrix, Aladhan, Geocoding. |
| 2026-08-28 | 3. Rate limits | 30/min nearby+travel, 60/min autocomplete, per user. |
| 2026-11-26 | Auth/ops hardening | Strict `JWT_SECRET`, login/signup rate limits, refresh grace window (no random logouts), session revocation on password change, DB health check, `dotenv` production fix, `TRUST_PROXY`, Next `proxy.ts` rename, working ESLint flat config. |
| 2026-11-26 | Validation/data model | Zod schemas on auth, trips, locations, activities, expenses, budget, places, and nearby/query params. Prisma indexes on Trip/Activity/Location/Expense; money moved from `Float` to `Decimal(12,2)` (applied with `db push`) with number serialization for the web client. |
| 2026-11-26 | Geoapify provider | Auto-selects Geoapify when `GEOAPIFY_API_KEY` is set for places, mosque/halal/activity search, autocomplete, geocoding/reverse geocoding, and routing travel times; Google remains the fallback. Verified mosque/halal/recommendation routes and country resolution with a live Geoapify key. |
| 2026-11-26 | Nearby now | Context-aware Nearby tab: today's-plan/GPS/trip-area modes, 1/5/15 km radii, mosques/halal/explore tabs, prayer/meal-aware tab suggestions, retry/partial-failure handling, and coordinate-aware halal/activity endpoints. |
| 2026-11-26 | Route nearby + MapLibre | Added today's-route corridor search (Geoapify polyline places), 250/500/1000 m buffers, and replaced the Google Maps tab with MapLibre + OpenFreeMap, including a bundled worker for Turbopack. |
| 2026-11-27 | Mobile, landing, FX | Mobile polish (compact today stats, wrapped trip tabs, natural planner scrolling), new landing page focused on prayer/Halal/mobile/FX, and multi-currency expenses converted using the historical rate for each expense date. |
| 2026-11-27 | UI revamp foundation | Blue primary action colour, shared `PageHeader`, mobile bottom navigation (Today/Trips/Globe/Profile), shared field styles, dashboard/trips/profile header cleanup, and a written UI revamp plan in `UI_REVAMP_PLAN.md`. |
| 2026-11-27 | UI final polish | Compact mobile trip actions, collapsible globe destinations, mobile nearby mode select, planner micro-text, skip link/focus styles, responsive admin containment, skeletons, Geoapify trip-cover proxy, and 390/768/1440 regression pass. |
| 2026-11-27 | Dark mode | Added system-aware dark theme with a navbar toggle, persisted preference, dark palette overrides for cards/forms/tinted panels, and verified dashboard, trips, trip detail, nearby, expenses, landing and login. |
| 2026-11-27 | View-only sharing | Added `Trip.shareToken`, owner enable/revoke endpoints, public read-only trip route, share dialog, and a mobile-friendly `/shared/[token]` guest itinerary page. Verified enable → public view → revoke → 404. |
| 2026-11-28 | PWA offline today pack | Added installable manifest/icons, production service worker, offline banner with dismiss, and a self-contained `/offline.html` viewer. Trip pages now cache the plan, today’s prayer times, expenses, budget and last-viewed nearby places in `localStorage`; verified offline fallback for an app route and desktop/mobile light + dark rendering. |
| 2026-11-28 | Guest suggestions | Added `GuestSuggestion` model, public suggestion GET/POST routes with a 5-per-10-minute IP write limit, owner resolve/reopen/delete endpoints, a guest composer with per-activity context on `/shared/[token]`, an owner suggestions inbox inside the share dialog, and a badge for open suggestions. Verified guest post → public list → owner resolve/reopen, and desktop/mobile layouts. |
| 2026-11-29 | Production auth hardening | Added email verification with resend banner, one-hour password reset links, account deletion with cascade, HttpOnly `jwt`/`refresh` cookies, optional shared `COOKIE_DOMAIN`, Resend email delivery with console/dev fallback, and `User.tokenVersion` so password changes/resets invalidate access tokens immediately. Verified signup → verify → forgot → reset → delete through both API and browser flows. |
| 2026-11-29 | Group expenses | Added trip travelers, `paidBy` and `splitBetween` on expenses, a traveler editor, payer/split controls in the add-expense form, and a greedy “who owes whom” settle-up summary in the display currency. Verified API storage, equal-split math, desktop/mobile layouts and cleanup. |
| 2026-11-29 | CI | Added `.github/workflows/ci.yml` running web typecheck/lint/build and API typecheck/build on push and pull request. |
| 2026-11-29 | Prayer depth | Added per-user `prayerMethod`, `asrSchool` and `highLatitudeRule`, sent them to Aladhan, returned Hijri dates, added profile prayer settings, and added a Qibla-bearing card to the prayer tab. Verified method changes alter Fajr/Asr and the UI renders method, madhab, Hijri and Qibla on desktop/mobile. |
| 2026-11-29 | Community place trust | Added `PlaceVerification` with one verdict per user per place, authenticated GET/POST endpoints, and confirm/report controls on mosque and Halal cards with community labels, counts and last-confirmed dates. Verified upsert, counting, 401 without auth, persistence and mobile layout; cleaned test votes. |
| 2026-11-29 | Profile + Globe UI revamp | Rebuilt the profile around a hero identity card, verification/role badges, a four-stat strip, reorganized account/security/shortcut sections, a compact avatar upload control and a sidebar danger zone. Revamped the globe with a dark hero and live stats, primary actions plus compact view toggles, selected-trip overlays, a cleaner filter and a numbered destination list. Verified desktop/mobile/dark layouts with no overflow. |
| 2026-11-29 | Trip cover chooser | Rebuilt the new-trip cover section with three modes: automatic map preview, destination photo lookup (Geoapify Place Details + Wikipedia fallback) and manual upload/direct URL. Added `imageCredit`/`imageCreditUrl` storage, credit overlays on covers, and verified photo, map and URL flows end-to-end including cleanup. |
| 2026-11-29 | Tests + migrations | Extracted the expense settle-up algorithm into a pure helper, added 22 unit tests across web and API (`node:test`), wired `npm test` into CI, generated a baseline Prisma migration, marked it applied, and confirmed `prisma migrate status` is clean. |
| 2026-11-29 | Privacy, terms, export | Added `/privacy` and `/terms`, linked them from the landing footer, and added `GET /api/auth/me/export` plus a Profile → Your data download that includes account, trips, expenses, suggestions and trust votes. |
| 2026-11-29 | Playwright E2E | Added a browser smoke test covering signup, manual cover URL, trip creation, travelers/expense settle-up, sharing, guest suggestion, link revocation, data export and account deletion. Added Playwright config that starts API/web, plus a CI job with a disposable Postgres service and migrations. Verified the full flow passes in ~12s and cleans up its test account. |
| 2026-11-29 | Observability + deploy runbook | Added request IDs and structured API logs, `/health/live`, `/health/ready` and `/health` with version/uptime, production env warnings, web `/api/health`, root error/global-error/404 pages, and `DEPLOYMENT.md` covering environments, secrets, migrations, monitors, release and rollback. |
| 2026-11-29 | Sentry, uptime, deploy configs | Added optional Sentry for web/server/API, security headers, scheduled health checks with `scripts/check-health.mjs` and a GitHub Actions uptime workflow, plus Render and Vercel deployment configs. Removed all outstanding web lint warnings. |
| 2026-11-29 | Neon Object Storage | Replaced UploadThing with a Neon Object Storage `uploads` bucket. Added an authenticated API multipart upload route, switched avatar/cover uploads to it, changed the bucket to `public_read`, added AWS/Neon env wiring, removed UploadThing packages/routes, and verified uploads, public reads, listing and Next Image rendering. |
| 2026-11-29 | Vercel + Render auth | Fixed production login by adding a server-side `/backend/*` rewrite to the Render API and moving `NEXT_PUBLIC_API_URL` to the Vercel origin. Auth cookies now live on the web origin, so Next server components can read sessions. Verified public production login reaches `/dashboard`. |
| 2026-11-29 | Dependency security | Cleared all `npm audit` findings in both projects. API: Express 4.22.3, Prisma 7.10.1, `effect` override 3.22.5 (20 → 0). Web: Next.js 16.4.6 plus transitive build-dependency fixes (22 → 0). Verified Prisma generate, unit tests, typecheck, lint and production builds, and merged the API fix to `master` so Render picks it up. |
| 2026-11-29 | Cross-origin OAuth | Fixed Google/GitHub login on the split Vercel + Render deployment. The API callback now hands the session to the web app in the URL fragment, and the web callback exchanges it for HttpOnly cookies on the web origin. Added unit tests and verified the exchange in a real browser. |
| 2026-11-29 | OAuth error UX | Added readable login-page messages for Google/GitHub cancellation, missing provider accounts and session failures. Verified on production at mobile size without breaking email login. |
| 2026-11-29 | Trip membership model | Added `TripRole` and `TripMember`, backfilled all trips with their creator as `OWNER`, and made trip/location/activity/budget/expense routes check membership. Dropped the unused `VerificationToken` model. Applied and verified the migration on production (58 trips → 58 owners) after confirming Render's live build command does not run migrations. |
| 2026-11-29 | API pagination + pooling | Added `page`/`limit` pagination to the admin users, trips and locations endpoints, updated the admin dashboard with per-section controls, and bounded the Prisma `pg` pool with `DATABASE_POOL_MAX`. Verified production totals (35 users, 58 trips, 176 locations) and page-2 navigation. |
| 2026-11-29 | Role-based trip sharing | Owners can invite existing accounts as editors or viewers, change roles, remove members, and members can leave. Enforced membership ACLs across trips, locations, activities, budgets and expenses; the trip UI hides actions and shows a read-only Locations list for viewers. Verified owner, editor and viewer behavior in the API and a browser. |
| 2026-11-29 | Trip-page hydration fix | Suppressed a text mismatch caused by formatting activity times in the viewer's timezone on the client vs UTC during SSR. Verified the production trip page now hydrates without errors. |
| 2026-11-29 | Planner optimistic locking | Added `ItineraryActivity.version` and compare-and-swap updates. Stale or racing edits return `409`, and the planner reloads with a clear notice. Applied the additive migration to production before deploy and verified stale and concurrent writes. |
| 2026-11-29 | Background job queue | Added a Postgres `EnrichmentJob` queue with `SKIP LOCKED` claiming, an in-process worker, exponential backoff, retention cleanup, and job endpoints. Activity recommendations now return `202` + a job id and are polled by the planner; enqueue took 134 ms while 60 places were fetched. |
| 2026-11-29 | Split trip-page reads | Added a trip shell endpoint (metadata, locations, role, counts) and moved activity loading client-side so the initial trip payload no longer grows with the planner. The overview shows loading/error states, the offline pack waits for activities, and share tokens are no longer exposed to editors or viewers. |
| 2026-11-30 | Offline-first planner | Added a durable offline mutation queue for activity and expense creates/updates/deletes, idempotent client ids, reconnect replay, conflict handling, and PWA sync status. Verified offline additions sync after reconnect in both local and production browsers. |
| 2026-11-30 | Regression coverage + case study | Added Playwright coverage for role changes (owner → viewer → editor → leave) and offline activity/expense sync. Both tests pass against a disposable Neon branch. Added `CASE_STUDY.md`, `DEMO.md` and a root `README.md` to make the project easy to evaluate. |
| 2026-11-30 | Automatic migrations (reverted) | Tried a `prestart` hook to apply migrations on start. It worked locally but prevented the Render service from starting, so it was reverted. Migrations stay in the build command. |
| 2026-11-30 | Security headers | Added HSTS, Cross-Origin-Opener-Policy and X-Permitted-Cross-Domain-Policies, and disabled X-Powered-By. Verified the headers on the production web deployment. |
| 2026-11-30 | Calendar export | Added an authenticated ICS endpoint and a Calendar button for every trip role. The file contains a trip-wide event plus timed activities; owner and viewer access are covered in E2E. |
| 2026-11-30 | Accessibility audit | Added an axe Playwright audit for login, dashboard and the trip page, failing on serious or critical WCAG 2.1 AA issues. Fixed inactive tab and active nav contrast. Full E2E suite: 4/4. |
| 2026-11-30 | Migration lock fix | Render's build did run migrations; the repeated P1002 came from a stale Prisma advisory lock left by the pooled connection. `prisma.config.ts` now targets the direct Neon URL for the CLI, the stale lock was terminated, and `migrate deploy` completes cleanly. |
| 2026-11-30 | Shared photo memories | Added a paginated trip photo gallery backed by Neon Object Storage. Owners/editors upload, uploaders/owners edit captions and delete, viewers read. Trip and account deletion clean up stored objects. Covered by unit tests, API permission checks, and the full E2E suite (4/4). |
| 2026-11-30 | Trip duplication | Added a duplicate endpoint and header button. Copies metadata, locations, activities and budget into the requester's account as owner; excludes expenses, photos and guest suggestions. Viewer duplication, custom title/dates, invalid dates and outsider access are covered. |
| 2026-11-30 | Calendar import | Added an `.ics` import endpoint and planner upload. Parses timed and all-day events, skips invalid or duplicate events, caps at 100 events / 512KB, and is editor/owner only. Covered by unit tests, API checks and E2E. |
| 2026-11-30 | Vercel key cleanup | Removed the legacy UploadThing token and the unused client-side Google Maps key from Vercel. Production now has only `API_PROXY_TARGET` and `NEXT_PUBLIC_API_URL`; no web code references remain, and maps use MapLibre/OpenFreeMap. |
| 2026-11-30 | Currency preferences | Added a saved preferred currency and opt-in auto-convert default. Trip expenses use it by default while keeping the per-trip selector; expanded the currency list to 60+ codes with readable labels. Covered by API tests and E2E. |
| 2026-11-30 | Currency preference refresh | Expense panel re-reads the saved preference on mount so a client-cached trip page picks up auto-convert changes immediately. Added a “Save profile” hint to the currency section. |
| 2026-11-30 | Budget currency conversion | Changing a budget's currency now converts the total and category limits at the current rate before saving, with a visible note and manual edit. Production verified 8,000,000 IDR → 1,797.13 MYR with matching category totals. |
| 2026-11-30 | Trip local currency | Added a trip-level currency. New expenses and budgets default to it, owners/editors can change it from the trip header, and viewers see it read-only. Existing preferred-currency display conversion still applies. Covered by unit tests and E2E. |
| 2026-11-30 | Printable itinerary | Added `/trips/:id/print` with a print-optimized day-by-day plan, saved places and a Print / Save PDF action. Print CSS hides navigation and actions and avoids breaking days across pages. Covered by E2E. |
| 2026-11-30 | Design language | Replaced the generic blue SaaS look with “The Intentional Journey”: parchment/ink/emerald/saffron tokens, Fraunces + Manrope, a mihrab arch motif, photo-led editorial cards, and a prayer-aware day timeline. Reworked the landing, navbar, dashboard, trip cards, login and mobile tab bar; kept dark mode and WCAG AA clean. Research and rules live in `DESIGN.md`. |
| 2026-11-30 | Trip workspace + globe identity | Extended the design language into the trip page and globe: cinematic cover with serif title, pill tabs, editorial overview and day summary, warm map controls, and a deep-emerald globe hero with warm route arcs. Fixed the older panels' contrast (gray tokens, select labels) so axe is clean on every trip tab and the globe in both themes. Full E2E: 10/10. |
| 2026-11-30 | Planner + expense card polish | Rebuilt the planner activity card around a serif title and one horizontal action row, softened the travel/address rows and made the mobile day selector a 2×2 grid. The expense list now uses serif titles and amounts, category chips and a quiet delete. Discover/Places sub-tabs wrap instead of clipping. axe clean on planner, discover, places and expenses; full E2E 10/10. |
| 2026-11-30 | Booking import | Paste a flight, hotel or train confirmation. A deterministic parser finds the date/time anchors, keeps the surrounding title, and previews the stops before anything is written. Handles ISO, day/month, month-name and 12-hour times, applies the traveller's timezone, filters stops outside the trip, and deduplicates. Server parser has 9 unit tests; two E2E flows cover preview/import and the error cases. |
| 2026-11-30 | Offline map regions | The Map tab can download the vector tiles, styles, sprites, glyphs and low-zoom raster base around a trip's saved stops, capped at 400 tiles. A dedicated `musafir-map-tiles-v1` cache is served cache-first by the service worker; the SW version was bumped without wiping downloaded regions. The panel shows tile/size estimates, progress, storage headroom, and remove/update actions. Verified in a production build: 76 tiles / 28.5 MB, then tile and style fetches returned 200 with the browser offline. Pure tile math has 7 unit tests; a 13th E2E covers the panel states. |
| 2026-11-30 | Polish + offline reload | Unified the account flows behind a shared auth shell, rebuilt the add-location screen, gave the admin panel an editorial header/nav/stats, tightened the legal reading column, and aligned the error, 404, skeleton and activity dialog surfaces. The service worker now caches visited pages (12-page cap) so a trip shell reloads offline; the cache is cleared on logout and account deletion. Verified in production: offline reload rendered the trip and the downloaded map. |
| 2026-11-30 | First-run onboarding | New accounts get a Start here guide with three steps, a Create my trip action and a one-click sample trip. The sample endpoint creates a four-day Osaka/Nara/Kyoto trip with 5 stops, 11 activities and a MYR 6,000 category budget, rate-limited and made for the current user as owner. Covered by a 14th E2E flow; API suite 61/61 and web build pass. |
| 2026-11-30 | Beta feedback loop | Added a `Feedback` model and migration, a rate-limited `POST /api/feedback`, an admin paginated inbox, and an in-app feedback dialog reachable from the navbar and profile. The dialog captures the current page, has loading/error/success states and is capped to the viewport on mobile. API schema tests cover length and trimming; a 15th E2E flow sends feedback and verifies it in the admin inbox. |
| 2026-11-30 | Draft trips | Added `Trip.isDraft` and a draft creation path with a day count. The planner, overview, cards, shared view and print hide placeholder dates and label the trip as a draft. A `Set dates` dialog moves every activity and expense in a transaction, preserving day/time; calendar export and date-bound imports are blocked until dates exist. Seven validation tests; a 16th E2E creates a draft, plans an activity and expense, sets dates and verifies both shifted. |
| 2026-11-30 | Date options | Added `TripDateOption` so a draft can keep up to 10 candidate windows with labels. The overview card adds, removes and applies options; applying moves the whole plan. Set dates now also works on dated trips as Change dates, so a chosen window can be changed without losing the plan. Date options are copied on duplicate. API tests 74/74; a 17th E2E adds and applies an option and verifies the activity shift. |
| 2026-11-30 | Date options: price watch | Each candidate window can carry a target fare + currency, an airline or route, and a note. The add form keeps these optional, the card shows a fare badge and details, and duplicates copy them. Two schema tests; the date-options E2E now fills and verifies the fare, airline and note. |
| 2026-11-30 | Android Play Store build | Added a Trusted Web Activity wrapper in `android/` (`app.musafirgo.twa`), a signed AAB/APK from a local upload keystore, a GitHub Actions release workflow, branded launcher/adaptive icons, the 512 icon, 1024×500 feature graphic, six 1080×1920 screenshots, `/.well-known/assetlinks.json` with the upload fingerprint, and a full Play Console runbook. PWA manifest colors now match the brand. |
| 2026-12-01 | Facebook sign-in | Replaced GitHub OAuth with Facebook Login (email + public_profile, Graph API v23.0). Added a public provider-status endpoint so login only renders configured providers, updated admin/setup/status, and kept Google/email unchanged. Verified the redirect and conditional button with dummy credentials; API 76/76, E2E 18/18. |
| 2026-12-01 | Play release kit | Added a one-command release script that builds the signed AAB/APK and a Play upload zip with the icon, feature graphic, screenshots, listing copy and checksums. Validated the AAB with bundletool. Created a verified Play review account with the sample trip, added a public account-deletion page, disclosed social/monitoring providers, and added an auth regression test. |
| 2026-12-01 | Traveler profiles and follows | Added public handles (`@username`) with reserved-name checks, backfill on sign-in, profile editing, a traveler directory with debounced search, public profiles and follower/following lists. One-way follows become friends when mutual, and follows never grant trip access. Trip members can now be invited by email or @username, with `optionalAuth` for public profiles and new search/follow rate limits. Privacy and Play data-safety copy now disclose the public profile. API 81/81; a 19th E2E covers the full follow, friendship and username-invite flow. |
| 2026-12-01 | Auth form harden | Found during production smoke that submitting the sign-in form before React hydrated fell back to a native GET, putting the password in the URL. Auth forms now use `method="post"` and keep their submit button disabled until hydration, with a no-JavaScript regression test. Rotated the Play review password after the test. API 81/81, E2E 20/20; production login, traveler search and public profile verified on mobile. |
| 2026-12-01 | Profile discovery opt-out | Added a `discoverable` preference (default on) so travelers can leave the public directory while keeping a working profile link. Search now excludes hidden profiles; the profile page shows the current state and a one-click path to change it. Privacy copy mentions the control. Added validation tests and an E2E that hides, checks direct-link access, then rejoins search. API 82/82, E2E 21/21. |
| 2026-12-01 | Follow notifications | Added a `Notification` model and endpoints for the latest follows, unread count and mark-read. Following creates one notification per follower and unfollowing removes it; both cascade with account deletion. The navbar has a polling bell with an unread badge, and `/notifications` offers one-tap follow back. Updated the follow E2E to assert the notification flow. API 82/82, E2E 21/21 in production mode. |
| 2026-12-01 | TWA verification fix | Switched the embedded `asset_statements` from a hard-coded upload-key fingerprint to the recommended `web` namespace pointing at production. Play re-signing now only needs the website fingerprint, with no AAB rebuild. Rebuilt the signed kit and verified the full-screen TWA on the API 37 emulator. Added `android/scripts/preflight.sh` to check the AAB, signing files, support email, review account, production URLs and asset links; it correctly blocks on the remaining support-email TODO. |
| 2026-12-01 | Play listing support email | Set `support@musafirgo.app` as the listing support contact, data-safety deletion contact and the contact on the privacy, terms and account-deletion pages. The preflight now passes; the only remaining warning is the Play app-signing fingerprint, which can only be added after the first upload. |
| 2026-12-01 | Facebook Login live | The Meta app ID and secret are now set on Render. `/auth/providers` reports `facebook: true`, the production button appears, and it redirects to Facebook OAuth v23.0 with the correct callback and `email,public_profile` scope. |
| 2026-12-01 | EAS Submit setup | Linked the EAS project `@merapu-development/musafir-go` (ID `890e6e47-1076-44a0-91ab-4136e2e0a103`) in `app.json`, pinned the Android package, set the submit profile to the Play internal track, and added a gitignored service-account key path. Added `android/scripts/submit-eas.sh`, which stages a submit-only project because EAS cannot parse the wrapper's Kotlin DSL. Submission is waiting on the Google Play service account JSON and the Play Console app. |
| 2026-12-01 | Share cards | Added Open Graph/Twitter metadata with a brand card, plus per-traveler share titles, descriptions and canonical URLs on `/u/[username]`. Refreshed the Play listing copy with the traveler/follow feature, the 1.0.0 what's-new text and the six-screenshot count. |
| 2026-12-02 | AI planner timezone repair | A Phuket/Hat Yai trip started at 23:30 because one stop geocoded to Los Angeles and became the trip timezone. AI drafts now resolve the zone from the majority of stops, set destination coordinates from the inlier centroid, and use a median fallback. The planner groups and formats in the trip timezone, so 07:30 stays 07:30 on any device. Repaired the trip to `Asia/Bangkok`, moved activity and expense times back to local, re-geocoded 18 stops into Thailand and deduplicated them. API 106/106, web 24/24; verified 07:30–09:30 on the dev site. |
