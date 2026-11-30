# Musafir-Go — case study

A production-shaped travel planner for Muslim travellers, built as a
Next.js PWA and an Express/Prisma API, deployed on Vercel + Render with Neon
Postgres and Neon Object Storage.

**Live:** https://musafirgo.vercel.app

---

## The problem

Most trip planners stop at a list of places. A real trip needs:

- a day-by-day plan with travel time between stops
- prayer times, mosques and Halal food around each stop
- shared itineraries with real permissions, not just a public link
- expenses that can be split between travellers
- something that still works when the signal drops

Musafir-Go is a focused answer to that, not a generic itinerary generator.

---

## What it does

| Area | Capability |
|---|---|
| Trips | CRUD, covers, saved places, map, 3D globe |
| Planner | Timed activities, travel-time estimates, drag ordering, day moves |
| Sharing | View-only links, guest suggestions, owner inbox |
| Roles | Owner / editor / viewer with server-enforced ACLs |
| Money | Multi-currency expenses, payer/split, settle-up, budgets; a trip currency sets defaults and budget currency edits convert limits |
| Currency | Preferred display currency with opt-in auto-conversion and 60+ currencies |
| Calendar | Download the trip and its activities as an ICS file |
| Booking import | Paste a flight, hotel or train confirmation, preview the parsed stops, then add them to the planner |
| Offline map | Download the map around a trip's stops; styles, labels and vector tiles are served from the cache when the signal drops, and visited pages reopen offline |
| Draft planning | Create a trip without dates, plan the days, then set the dates and shift activities and expenses together |
| Date options | Keep candidate date windows with a target fare, airline and note, apply one when the fare is right, and switch later |
| Onboarding | A first-run guide and a one-click sample trip (Osaka, Nara & Kyoto) with stops, activities and a budget |
| Feedback | In-app beta feedback from the navbar or profile, stored with the current page and shown in the admin inbox |
| Android | Trusted Web Activity wrapper with a signed AAB, Play assets and Digital Asset Links |
| Print | Clean printable itinerary with a Save-as-PDF action |
| Import | Bring events from an `.ics` file into the planner |
| Photos | Per-trip gallery backed by Neon Object Storage, with caption and member permissions |
| Templates | Duplicate a trip's itinerary and budget without copying expenses or photos |
| Muslim features | Prayer times, Qibla, nearby mosques and Halal places |
| Offline | Today pack, local-first activity and expense edits, reconnect sync |
| Accounts | Email/password, Google/Facebook OAuth, verification, reset, export, deletion |
| Admin | Users, trips, locations, live nearby places, integration status |

---

## Design language

The product's differentiator is prayer- and Halal-aware planning, but the first
UI read like generic blue SaaS. I studied Wanderlog (legible, map-first),
Polarsteps (emotional, photo-led), Roadtrippers (route-first), TripIt
(utilitarian) and HalalTrip (prayer/Halal utility).

The gap: mainstream planners are beautiful but faith-blind; Muslim utilities
solve prayer and Halal but feel like reference tools. Musafir-Go now occupies
the middle — an editorial travel journal where prayer is a first-class stop on
the day timeline.

**The Intentional Journey** uses:

- parchment, ink, deep emerald and saffron instead of blue gradients
- Fraunces for display type and Manrope for UI
- a mihrab arch motif for photography and destination cards
- full-bleed, editorial trip cards and a prayer chip in the hero
- a fixed deep-emerald brand panel in both themes for contrast
- a saffron active rule and a quieter, softened destructive action

The system is documented in [`DESIGN.md`](./DESIGN.md), including tokens,
component rules and accessibility expectations.

---

## Architecture

```text
Browser (Next.js PWA)
  │
  ├─ /backend/*  ──rewrite──▶  Render API  ──▶  Neon Postgres
  │                                  │
  │                                  ├─▶ Neon Object Storage (uploads)
  │                                  ├─▶ Geoapify / OpenFreeMap / Aladhan
  │                                  └─▶ in-process job worker
  │
  ├─ localStorage offline pack + mutation queue
  └─ service worker (app shell + offline page)
```

- **Web:** Next.js App Router, React 19, Tailwind, MapLibre
- **API:** Express, Prisma 7, Zod, Passport
- **Data:** Neon Postgres, pooled connection, Prisma migrations
- **Media:** Neon Object Storage (`public_read` bucket, uploads through the API)
- **Deploy:** Vercel (web), Render (API), GitHub Actions CI

---

## Hard problems and how they were solved

### 1. Cross-site auth on `vercel.app` + `onrender.com`

Login succeeded on the API but the Vercel server could not read the cookies,
because they belonged to the Render host.

**Fix:** a same-origin `/backend/*` rewrite on Vercel. The browser only talks to
the web origin, cookies live there, and Next server components can read the
session. Documented in `DEPLOYMENT.md`.

### 2. OAuth after the proxy

Google/Facebook still redirect to the API callback. Setting cookies there does not
help the web origin.

**Fix:** the callback redirects to `/auth/callback` with the session in the URL
**fragment**; the web page exchanges it for `HttpOnly` cookies on its own origin.
Fragments are not sent to servers or in `Referer`, and the page removes them
immediately.

### 3. Roles without breaking existing trips

Sharing started as a view-only token. Real collaboration needed permissions.

**Fix:** `TripMember (tripId, userId, role)` with a backfill of every existing
trip to its creator as `OWNER`. Every trip, location, activity, budget and
expense route checks membership. The UI hides actions a role cannot use:
owners manage, editors edit, viewers read.

### 4. Two editors on one timeline

Dragging one activity while someone else edits it silently overwrote changes.

**Fix:** `ItineraryActivity.version` with compare-and-swap updates. A stale or
racing write returns `409` with the current row; the planner reloads and shows a
notice instead of overwriting.

### 5. Offline edits without duplicates

An offline create can succeed on the server but lose the response.

**Fix:** client-generated `clientId` on activities and expenses, unique in the
database. A retried create returns the existing row. The browser keeps a
`localStorage` mutation queue, coalesces create→edit→delete, replays on
reconnect, and uses the activity version for conflicts.

### 6. Slow provider fan-out

Recommendations can make 8–12 provider calls per location; holding the HTTP
request open was fragile.

**Fix:** a Postgres-backed `EnrichmentJob` queue claimed with
`FOR UPDATE SKIP LOCKED` by an in-process worker. Exponential backoff, terminal
failure, retention cleanup. `POST /enrichment/recommendations` returns `202` and
the planner polls `GET /api/jobs/:jobId`.

### 7. A trip payload that kept growing

The trip page loaded every location and activity on every visit.

**Fix:** `GET /api/trips/:id/shell` returns metadata, locations, role and counts.
The page paints from the shell and loads activities client-side. Expenses,
prayer, nearby and map already load per tab.

---

## Security and privacy

- `HttpOnly`, `Secure`, `SameSite` cookies; short access token + rotating refresh
- Token versioning so password changes revoke sessions
- Per-user and per-IP rate limits on auth and provider routes
- Zod validation on every write
- Email verification, password reset, data export, account deletion
- Share tokens only returned to owners
- Uploads validated and stored outside the app server
- Optional Sentry, request IDs, structured logs, DB-backed health checks

---

## Testing and CI

- Unit tests: password hashing, token hashing, validation, pagination, role
  helpers, job backoff, offline client ids
- Playwright smoke flow: signup, covers, expenses, sharing, suggestions,
  export, deletion
- axe accessibility audit: fails on serious or critical WCAG 2.1 AA issues
  across login, dashboard and a trip page
- Playwright collaboration flow: invite/viewer → editor → leave; offline
  activity/expense sync
- GitHub Actions: API tests, web tests, production builds, E2E against a
  disposable Postgres service
- Uptime workflow hits the production health endpoints

---

## Production lessons

1. **A green local build is not a deployment.** The first production login
   failed because of cookie scope, not credentials.
2. **Migrations need a direct connection.** Render's build did run
   `prisma migrate deploy`, but Neon's pooled connection left Prisma's advisory
   lock held. Later builds timed out with `P1002` and kept the previous
   instance. `prisma.config.ts` now uses the direct Neon URL for the CLI, and
   the stale lock was cleared.
3. **Hydration is a timezone problem.** Activity times rendered in local time
   on the client and UTC on the server. The fix keeps local time and suppresses
   the mismatch on that line.
4. **Small UI stacking bugs matter.** The offline banner initially covered a
   dialog's submit button. Modals now sit above it.
5. **Least privilege applies to share tokens.** Adding viewers exposed the
   owner's share token in the full trip response; it is now owner-only.

---

## What I would do next

- Inbox sync for booking emails (paste-and-preview import shipped)
- Route-corridor caching for long road trips (stop-centred regions shipped)
- A native shell (Expo) once beta usage justifies it
- Move provider enrichment to a dedicated worker if traffic grows

---

## Links

- Deployment: [`DEPLOYMENT.md`](./DEPLOYMENT.md)
- Improvement log: [`improvementplan.md`](./improvementplan.md)
- Demo script: [`DEMO.md`](./DEMO.md)
- Design language: [`DESIGN.md`](./DESIGN.md)
- API: https://travel-planner-api-jeu3.onrender.com/health/ready
