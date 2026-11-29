# Musafir-Go portfolio & product roadmap

Last updated: 2026-11-27

## Context

The final-year project is already complete. From here the goals are:

1. Make it a **strong portfolio project** that shows product thinking, architecture
   and execution.
2. Keep it **cheap and maintainable** enough to run with real users.
3. Turn it into a **potentially useful app** rather than a feature museum.

The product bet stays the same:

> Not another generic itinerary builder. The best app for the **day of a Muslim
> trip**: next stop, next prayer, nearest mosque, Halal food, shared budget.

## Progress

- [x] View-only trip sharing via unguessable link
- [x] Public read-only guest itinerary page (mobile + desktop, dark mode)
- [x] Owner enable/revoke share link
- [x] Guest suggestions with activity context
- [x] Owner suggestion inbox: resolve / reopen / delete
- [ ] Guest comments threaded per activity
- [x] PWA offline today pack
- [x] Installable manifest + app icons
- [x] Service-worker offline fallback
- [ ] Expo native app
- [x] Email verification with resend banner
- [x] Password reset link + all-session revocation
- [x] Account deletion with password + DELETE confirmation
- [x] HttpOnly auth cookies and immediate access-token invalidation
- [x] Group expenses: travelers, payer, equal split, settle-up
- [x] Prayer depth: calculation method, Asr madhab, high-latitude rule, Hijri date, Qibla
- [x] Community trust signals for mosques/Halal places: confirm/report, counts, last confirmed
- [x] Neon Object Storage image uploads for avatars and trip covers
- [ ] Official/owner verification and moderation queue
- [ ] Custom expense shares / receipt photos
- [x] CI workflow for web + API typecheck/lint/build
- [x] API + web unit tests in CI
- [x] Baseline Prisma migration and `migrate deploy` workflow
- [x] Playwright browser E2E with a disposable Postgres service in CI
- [x] Request IDs, structured logs, health/readiness endpoints and web error boundaries
- [x] Deployment runbook and environment checklist
- [x] Sentry integration (enabled by DSN, no-op without one)
- [x] Scheduled uptime workflow and health-check script
- [x] Render/Vercel deployment configs
- [ ] Provision staging/production hosting and databases
- [x] Privacy policy and terms pages
- [x] Account data export

---

## The most important decision: do not build native yet

You have two realistic paths:

### Path A — PWA first (recommended)

- Keep the Next.js app.
- Add installable PWA, offline “today pack”, and local notifications where supported.
- Works on Android and iPhone immediately.
- Cheapest to maintain.
- Enough for a portfolio, a private beta, and validating whether people open it
  **during** a trip.

### Path B — Expo native app

- Better long-term product feel.
- Better notifications, SecureStore, background location and app-store presence.
- But it doubles UI maintenance and requires EAS builds and store releases.

**Recommendation:** PWA + sharing + offline first. Build the Expo app only after
you know real users want the travel-day experience. If you do build mobile, start
with Android only and keep the web planner as the deep-editing surface.

---

## What to prioritize now

### 1. Sharing and guests (highest product value)

Travel is a group activity. A solo planner will never spread.

Minimum useful version:

- One invite link per trip
- Owner / editor / guest roles
- Guest can open the trip without paying
- View-only first
- Comments or a suggestions inbox next
- Read-only forever after the trip ends

This is more important than another planning feature.

### 2. Offline today view (highest travel-day value)

Cache:

- Today’s activities
- Next prayer times
- Saved nearest mosque / Halal places
- Budget snapshot

Show an honest “Offline — saved copy” state and sync when back online.
Do not promise offline map tiles yet.

### 3. Notifications

- Next activity reminder
- Next prayer reminder
- “Leave now” using travel time later

PWA notifications are limited on iOS; if this becomes a real requirement, move
to the Expo app.

### 4. Prayer depth

- Calculation method (JAKIM, MWL, ISNA, etc.)
- Asr madhab
- Timezone
- High-latitude rule
- Qibla
- Hijri date
- “Mosque reachable before next prayer”

This is the most credible differentiator against Wanderlog/Google.

### 5. Verified Halal / mosque layer

Do not claim global Halal accuracy from OSM.

Start with one region (Malaysia/Indonesia) and add:

- Recommend / confirm / report incorrect
- Last verified date
- Verifier count
- Clear labels: unverified, community-confirmed, owner-confirmed

This is a trust moat, but only if you keep it honest.

### 6. Group expenses

- Who paid
- Split equally or custom
- Historical FX conversion
- Settle-up summary

Families need this more than a prettier timeline.

### 7. Production basics

- Email verification and password reset
- Account deletion and data export
- HttpOnly web tokens (or BFF)
- Sessions / sign out everywhere
- CI: typecheck, lint, tests, build
- Sentry + uptime monitoring
- Prisma migrations and backups
- Redis/Upstash rate limits if deployed beyond one instance
- Privacy and terms pages

### 8. Portfolio assets

A deployed app is not a portfolio by itself. Add:

- Live demo with a seeded demo account
- 2-minute walkthrough video
- Case study covering problem, decisions, architecture, trade-offs and results
- Architecture diagram and ERD
- Screenshots of mobile, desktop and dark mode
- A short “what I would do next” section

---

## 10-week plan

### Weeks 1–2 — product baseline

- Deploy staging and production.
- Add CI, Sentry and uptime monitoring.
- Add email verification, password reset, account deletion.
- Move web auth away from JS-readable tokens.
- Commit Prisma baseline migration and test restore.
- Add privacy/terms pages.
- Add a README case-study section.

### Weeks 3–4 — sharing

- `TripMember` and invite tokens.
- Owner / editor / guest permissions.
- View-only guest trip page.
- Share link copy + WhatsApp share.
- Basic guest onboarding.

### Weeks 5–6 — offline + PWA

- PWA manifest and install prompt.
- Service worker caching for app shell.
- Offline today pack in IndexedDB.
- Sync on reconnect.
- Offline indicator and stale-data messaging.

### Weeks 7–8 — prayer depth + verified places

- Prayer settings, Qibla, Hijri.
- Mosque reachability before next prayer.
- Halal/mosque confirm/report.
- Better empty and loading states.

### Weeks 9–10 — beta and portfolio

- Recruit 20–50 beta users from Muslim travel communities.
- Measure:
  - Trips created → trips shared
  - Opens during trip dates
  - Nearby searches per active trip
  - Offline usage
  - Retention after trip
- Record demo video and write the case study.
- Decide whether Expo native is justified.

---

## Feature backlog after that

1. Group expense splitting
2. Comments / suggestions inbox
3. Booking import (flights/hotels) or calendar sync
4. Affiliate links for hotels/activities
5. Narrow AI add-on: “fill gaps around prayer and travel time”, not generic itinerary writing
6. Expo Android app
7. iOS app
8. Offline map regions
9. Shared photo memories after the trip

---

## Costs to keep an eye on

- Neon Postgres: free/cheap tier is enough for beta.
- API host: Render/Fly/Railway low tier.
- Geoapify: 3,000 credits/day; cache and limit recommendations.
- MapLibre/OpenFreeMap: no key.
- Sentry/Upstash: free tiers.
- Neon Object Storage: included with the Neon branch; watch storage and egress.

A realistic beta can run for near-zero monthly cost if you keep the Google
dependencies out and cache aggressively.

---

## What not to do

- Do not build native and web simultaneously.
- Do not chase generic “AI itinerary generator” features.
- Do not claim worldwide verified Halal coverage.
- Do not add microservices, Kubernetes or real-time collaboration yet.
- Do not redesign the UI again before shipping sharing and offline.

---

## Honest recommendation

The app is already a strong portfolio piece. The next step is not more UI polish.
It is:

1. **Sharing** — so it is visibly collaborative.
2. **Offline today** — so it is credible as a travel app.
3. **Production basics** — so it is safe to put in front of real users.
4. **A case study + demo video** — so other people can evaluate the work quickly.

If 20–50 beta users actually open it during trips and share itineraries, then the
Expo native app is justified. Until then, a polished PWA is the better investment.

## Next 30 days

- Deploy production + staging.
- Add CI, Sentry, backups.
- Finish auth recovery and account deletion.
- Ship a view-only invite link.
- Add PWA offline today.
- Record a demo and write the case study.
