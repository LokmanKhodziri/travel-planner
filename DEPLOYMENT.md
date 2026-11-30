# Musafir-Go deployment runbook

Last updated: 29 November 2026

This is the practical checklist for running Musafir-Go outside localhost. It
assumes the current architecture: Next.js web + Express/Prisma API + PostgreSQL.

---

## 1. Environments

| Environment | Purpose | Database | Secrets |
|---|---|---|---|
| Local | Local development | Local/Neon dev DB | `.env` files |
| Development | `dev` branch testing | Neon `dev` branch | Dev secrets only |
| Staging | Pre-production testing | Separate Neon branch/database | Staging secrets |
| Production | Real users | Production Neon DB | Production secrets only |

See [`DEV_ENVIRONMENT.md`](DEV_ENVIRONMENT.md) for the hosted development
domain, branch workflow and one-time Render setup.

Never point staging at the production database. Never commit `.env` files.

---

## 2. Required configuration

### API

| Variable | Required | Notes |
|---|---|---|
| `DATABASE_URL` | Yes | Neon/Postgres pooled URL with TLS |
| `DATABASE_URL_UNPOOLED` | For migrations | Direct Neon URL; the CLI derives it from `DATABASE_URL` when unset |
| `DATABASE_POOL_MAX` | No | Max Postgres connections per API instance; defaults to `5` |
| `JWT_SECRET` | Yes | Long random value; rotate only with a plan |
| `FRONTEND_URL` | Yes | Public web URL, e.g. `https://app.example.com` |
| `API_URL` | Recommended | Public API URL, e.g. `https://api.example.com` |
| `CORS_ORIGINS` | Recommended | Comma-separated allowed web origins |
| `COOKIE_DOMAIN` | For subdomains | e.g. `.example.com` so web + API share auth cookies |
| `COOKIE_SECURE` | No | Defaults to `true` in production |
| `RESEND_API_KEY` | For email | Verification and password-reset delivery |
| `EMAIL_FROM` | Recommended | e.g. `Musafir-Go <no-reply@example.com>` |
| `GEOAPIFY_API_KEY` | Recommended | Maps, places, geocoding, photos |
| `GOOGLE_CLIENT_ID` / `GOOGLE_CLIENT_SECRET` | For Google sign-in | Google Cloud OAuth web client |
| `FACEBOOK_APP_ID` / `FACEBOOK_APP_SECRET` | For Facebook sign-in | Meta app with Facebook Login |
| `FACEBOOK_GRAPH_API_VERSION` | No | Defaults to `v23.0`; update if Meta retires it |
| `TRUST_PROXY` | Behind a proxy | `true` or the number of trusted hops |
| `JOB_WORKER_ENABLED` | No | In-process background worker; defaults to `true` |
| `JOB_POLL_INTERVAL_MS` | No | Queue poll interval in ms; defaults to `1500` |
| `APP_VERSION` | Optional | Release label exposed by health checks |

### Social sign-in

**Google**

1. Google Cloud → APIs & Services → Credentials → OAuth client ID (Web).
2. Authorized redirect URI:
   `https://travel-planner-api-jeu3.onrender.com/auth/google/callback`
3. Set `GOOGLE_CLIENT_ID` and `GOOGLE_CLIENT_SECRET` on Render.

**Facebook**

1. Create a Meta app at https://developers.facebook.com/apps and add
   **Facebook Login → Web**.
2. Valid OAuth redirect URI:
   `https://travel-planner-api-jeu3.onrender.com/auth/facebook/callback`
3. App domains: `musafirgo.vercel.app` and the API host.
4. Privacy policy: `https://musafirgo.vercel.app/privacy`
5. Data deletion: `https://musafirgo.vercel.app/account-deletion`
6. Set `FACEBOOK_APP_ID` and `FACEBOOK_APP_SECRET` on Render. Switch the Meta
   app to **Live** once test-user login works.
7. The API callback hands the session to the web `/auth/callback` in a URL
   fragment, exactly like Google.

`GET /auth/setup` on the API prints the exact callback URLs and whether each
provider is configured. Admin → System settings also shows the status.

### Web

| Variable | Required | Notes |
|---|---|---|
| `NEXT_PUBLIC_API_URL` | Yes | Public API URL baked into the build; with the same-origin proxy use `https://your-web-domain/backend` |
| `API_PROXY_TARGET` | For cross-site deploys | Server-only rewrite target, e.g. `https://api.onrender.com` |
| `NEXT_PUBLIC_POSTHOG_KEY` | No | Optional PostHog project key; analytics disabled when empty |
| `NEXT_PUBLIC_POSTHOG_HOST` | No | `https://us.i.posthog.com` or `https://eu.i.posthog.com` |

### Domain/cookie rule

`COOKIE_DOMAIN` is required when the web app and API are on **different
subdomains** (`app.example.com` + `api.example.com`). They must be same-site.
For localhost, leave it empty.

**No custom domain (Vercel + Render default):** use the same-origin proxy.

- Vercel `NEXT_PUBLIC_API_URL=https://your-web.vercel.app/backend`
- Vercel `API_PROXY_TARGET=https://your-api.onrender.com`
- Keep Render's `FRONTEND_URL`/`CORS_ORIGINS` pointing at the web URL.
- Redeploy the web app after changing `NEXT_PUBLIC_API_URL` or
  `API_PROXY_TARGET`.

This makes `/backend/*` rewrite to Render and keeps auth cookies on the web
origin, so Next.js server components can read them. OAuth also works without a
custom domain: the API callback redirects to the web `/auth/callback` with the
session in the URL fragment, and the web app exchanges it for HttpOnly cookies
on its own origin.

---

## 3. Build and start

### API

```bash
cd travel-planner-api
npm ci
npx prisma generate
npm run db:migrate        # prisma migrate deploy
npm run build
npm start
```

> **Render:** the build must run `npm run db:migrate` before `npm start`. The
> live service does. Migrations use the direct Neon connection (see
> `prisma.config.ts`); running them through the pooled URL can leave Prisma's
> advisory lock held and make the next build fail with `P1002`.

### Web

```bash
cd travel-planner-web
npm ci
npm run build
npm start
```

Set `NEXT_PUBLIC_API_URL` before `npm run build`, not only at runtime.

---

## 4. Database migrations and backups

- Migrations live in `travel-planner-api/prisma/migrations`.
- Apply with `npm run db:migrate` in the build, before the new API starts.
- `prisma.config.ts` uses the direct Neon URL (or `DATABASE_URL_UNPOOLED`) for
  the CLI, so PgBouncer cannot leave the advisory lock behind.
- If a build still reports `P1002`, terminate the idle session holding advisory
  lock `72707369` and redeploy.
- The baseline migration is already marked applied on the current database.
- `20261201120000_username_and_follows` adds public usernames and the follow
  graph. Existing accounts are backfilled with a generated handle the next time
  they load their profile or sign in, so no manual step is required.
- `20261201140000_profile_discoverability` adds the search opt-out preference.
- `20261201160000_follow_notifications` adds in-app follow notifications.
- `20261201180000_blocks_and_reports` adds blocks and private traveler reports;
  both cascade when either account is deleted.
- `20261201200000_trip_visibility` adds per-trip `PRIVATE` / `FOLLOWERS`
  visibility. Existing trips default to private; owners opt in from Share.
- `20261201220000_trip_share_notifications` extends notifications with an
  optional trip reference so existing followers are alerted when a plan is
  shared. Turning sharing off or deleting the trip removes those notifications.
- Test a restore from a Neon backup before relying on it.
- Do not run `prisma db push` in production.

Rollback strategy:

1. Keep the previous API build available.
2. Prefer forward-only migrations; avoid destructive changes in one deploy.
3. If a migration must be reverted, restore the database snapshot and redeploy
   the previous build. Never edit an applied migration file.

### Background jobs

Slow provider fan-out runs through a Postgres-backed `EnrichmentJob` queue.

- The API runs the worker in-process (`JOB_WORKER_ENABLED=true`, default).
- `POST /api/trips/:tripId/enrichment/recommendations` → `202 { jobId }`
- `GET /api/jobs/:jobId` → status, result and error
- Jobs retry with exponential backoff and are deleted after 7 days.
- Multiple API instances are safe: workers claim rows with
  `FOR UPDATE SKIP LOCKED`.

---

## 5. Health checks and monitoring

| Service | Endpoint | Expected |
|---|---|---|
| API liveness | `GET /health/live` | `200` |
| API readiness | `GET /health/ready` | `200` with `database: "up"` |
| Web | `GET /api/health` | `200` |

Set uptime monitors for:

- API `/health/ready` every 1–2 minutes
- Web `/api/health` every 1–2 minutes
- Alert after 2 consecutive failures
- Alert on `5xx` rate and p95 latency in hosting logs

The API adds `X-Request-Id` to every response. Include it when reporting a bug.
Failures and slow requests (>= 1.5s) are logged as JSON with the request ID.

### Error monitoring

Sentry is wired in for both apps and stays disabled until a DSN is configured:

- Web: `NEXT_PUBLIC_SENTRY_DSN` (browser), `SENTRY_DSN` (server/edge)
- API: `SENTRY_DSN`
- Optional: `SENTRY_ENVIRONMENT`, `SENTRY_TRACES_SAMPLE_RATE`

Web captures error-boundary exceptions and server request errors; the API
captures uncaught Express errors with the request ID and route. Existing route
handlers still log their own caught errors as structured JSON.

If you do not use Sentry, leave the DSNs empty. The app runs normally and logs
locally.

### Scheduled uptime checks

`.github/workflows/uptime.yml` runs `scripts/check-health.mjs` every 15 minutes.
Configure these repository variables:

- `PRODUCTION_API_HEALTH_URL` → `https://api.example.com/health/ready`
- `PRODUCTION_WEB_HEALTH_URL` → `https://app.example.com/api/health`

A failing check fails the workflow, which can trigger GitHub failure
notifications. Run the same script locally:

```bash
HEALTH_URLS="http://localhost:4000/health/ready,http://localhost:3000/api/health" \
  node scripts/check-health.mjs
```

---

## 6. Email and uploads- Configure `RESEND_API_KEY` and `EMAIL_FROM` before launch.
- Without Resend, verification/reset links are only logged in non-production.
- Uploads use the Neon Object Storage `uploads` bucket through the API.
- The bucket must be `public_read` so avatar and trip-cover URLs load directly. Objects use unguessable keys.
- Set `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_ENDPOINT_URL_S3`, `AWS_REGION` and `NEON_OBJECT_STORAGE_BUCKET` on the API.
- `neon deploy` provisions the bucket and pulls branch credentials.
- Verify storage with `npm run test:storage` (uploads, lists and reads back a small text file).
- Users can still paste a direct image URL if object storage is unavailable.

---

## 7. Deployment configs

- `render.yaml` defines the API web service, health check, build/start commands and required env keys. Set the `sync: false` values in the Render dashboard, including Neon Object Storage credentials.
- `travel-planner-web/vercel.json` sets the Next.js framework and Singapore region. Set `NEXT_PUBLIC_API_URL` and the Sentry keys in Vercel. For cross-site deployments, also set `API_PROXY_TARGET` and use the `/backend` URL described above.
- The Render build runs `prisma migrate deploy` before starting the API.
- The web build must run with the production `NEXT_PUBLIC_API_URL`; changing it requires a rebuild.

## 8. Security checklist
- `JWT_SECRET` is long, random and unique per environment.
- `COOKIE_SECURE` is not `false` in production.
- `COOKIE_DOMAIN` is configured for subdomains, or the web uses the same-origin `/backend` proxy.
- CORS allows only the real web origins.
- `TRUST_PROXY` matches the host/proxy setup so rate limits use real IPs.
- Rate limits are single-instance in-memory; use Redis/Upstash before scaling
  horizontally.
- Database backups and restore have been tested.
- Privacy and terms pages are linked from the footer.
- Account export and deletion have been smoke-tested.
- Dependencies are audited and updated.
- No secrets are committed.

---

## 9. Release flow

1. Run CI: web/API typecheck, lint, unit tests, build, Playwright E2E.
2. Apply migrations to staging.
3. Deploy API staging, then web staging.
4. Run the staging smoke checklist:
   - Sign up/login
   - Create a trip with each cover mode
   - Add an expense and check settle-up
   - Share a trip and leave a suggestion
   - Export and delete a test account
   - Check `/health/ready` and `/api/health`
5. Apply migrations to production.
6. Deploy API production, then web production.
7. Watch error logs and uptime for 15 minutes.
8. Keep the previous builds available for rollback.

---

## 10. Known operational limitations

- Rate limits are in-memory and single-instance; use Redis/Upstash before scaling.
- No background job queue.
- No automated database backup verification.
- No native mobile app or push notification delivery.
- Actual staging/production provisioning still requires hosting and database accounts.
