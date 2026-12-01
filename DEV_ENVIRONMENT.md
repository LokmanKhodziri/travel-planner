# Development environment

Last updated: 1 December 2026

This is the safe place to test new work. The production domain is only updated
when a change is promoted from `dev` to `v3` (API/web) and `main` (workspace).

## URLs

| Environment | Web | API | Database |
|---|---|---|---|
| Production | https://musafirgo.vercel.app | https://travel-planner-api-jeu3.onrender.com | Neon `production` |
| Development | https://musafirgo-dev.lokmankhodziri.com | https://musafir-go-api-dev.onrender.com | Neon `dev` |

The development web domain is attached to the Vercel project
`travel-planner-web-dev`, which deploys the `dev` branch. The API service
`musafir-go-api-dev` deploys the `dev` branch of `travel-planner-api`.

## Current status

- [x] Neon `dev` branch created, migrated and seeded with demo data
- [x] Vercel project `travel-planner-web-dev` created
- [x] `musafirgo-dev.lokmankhodziri.com` attached and verified
- [x] Vercel env: dev web URL and `/backend` proxy target
- [x] `dev` branches created for workspace, API and web
- [x] CI runs on `main` and `dev`
- [x] Render `musafir-go-api-dev` service created and healthy
- [x] `/backend` proxy verified through the dev web domain
- [x] Dev admin login and dev database verified
- [ ] **Database isolation correction** — see the warning below

Verified on 1 December 2026:

```text
GET https://musafirgo-dev.lokmankhodziri.com/backend/health/ready  -> 200
POST https://musafirgo-dev.lokmankhodziri.com/backend/auth/login   -> 200
GET https://musafirgo-dev.lokmankhodziri.com/backend/api/auth/me   -> 200
GET https://musafirgo-dev.lokmankhodziri.com/backend/api/trips     -> 12 dev trips
```

The dev response reports `service: musafir-go-api` and
`version: development`, so it is not production.

## Critical: verify the dev database host

The Render dev service must point at the Neon **dev** branch, not production.

| Environment | Neon host |
|---|---|
| Development | `ep-wild-forest-a1z70rn4-pooler.ap-southeast-1.aws.neon.tech` |
| Production | `ep-damp-credit-a1mgdrz9-pooler.ap-southeast-1.aws.neon.tech` |

If the dev service `DATABASE_URL` contains `ep-damp-credit-a1mgdrz9`, it is
using production data. Replace it with the pooled dev URL from
`.env.dev.local` and redeploy the dev API immediately.

Check from the workspace:

```bash
grep '^DATABASE_URL=' .env.dev.local
```

The host must start with `ep-wild-forest-a1z70rn4`.

Never run dev tests against the dev domain until this host is corrected.

A build and startup guard is configured on the dev service. The build preflight
runs before migrations, and the API checks again at startup. If `DATABASE_URL`
matches `PRODUCTION_DATABASE_HOST`, it exits with:

```text
Refusing to build: this non-production service points at the production database host
```

If the dev API goes offline after a deploy, this guard is doing its job.
Correct `DATABASE_URL` and redeploy.

## Branch workflow

```text
feature/*  ->  dev  ->  v3 (API + web)  ->  main (workspace, production pointers)
```

- Open feature PRs against `dev`.
- `dev` deploys automatically to the development domain.
- Test the change on the dev domain.
- Promote by merging `dev` into `v3` for the API and web repositories.
- Update the workspace `main` submodule pointers and deploy production.
- Workspace `dev` tracks the development pointers; workspace `main` tracks
  production.

CI runs for pushes to `main` and `dev`, and for every pull request.

## Neon

- Project: `travel-planner-app`
- Development branch: `dev`
- The branch is schema-only and was seeded with the dev admin and 10 demo trips.
- Production data is never copied into development.

The local, git-ignored file `.env.dev.local` contains the dev database URLs and
admin credentials. It is not committed. Get the connection strings again with:

```bash
neon connection-string dev --project-id wispy-grass-65269026 --pooled --prisma
neon connection-string dev --project-id wispy-grass-65269026 --prisma
```

Never commit these URLs. Put the pooled URL in `DATABASE_URL`. The direct URL
can go in `DATABASE_URL_UNPOOLED`, but it is optional: `prisma.config.ts`
derives the direct Neon URL by removing `-pooler` when it is absent.

### Dev account

```text
Email:    admin123@travel.com
Password: Admin123!
```

This account exists only on the development database. Do not reuse that
password anywhere else.

To reseed a fresh development branch:

```bash
cd travel-planner-api
export DATABASE_URL="<neon-dev-pooled-url>"
export DATABASE_URL_UNPOOLED="<neon-dev-direct-url>"
npx prisma migrate deploy
npm run db:seed:e2e-admin
npm run db:seed:demo
```

## Vercel (web)

Project `travel-planner-web-dev` is already created and connected to
`LokmanKhodziri/travel-planner-web`.

- Production branch: `dev`
- Domain: `musafirgo-dev.lokmankhodziri.com`
- Framework: Next.js
- Region: `sin1` from `vercel.json`

Environment variables:

```env
NEXT_PUBLIC_API_URL=https://musafirgo-dev.lokmankhodziri.com/backend
API_PROXY_TARGET=https://musafir-go-api-dev.onrender.com
```

The `/backend` rewrite keeps auth cookies first-party on the dev web domain.
If the Render URL is different, update `API_PROXY_TARGET` and redeploy.

## Render (API)

A blueprint is committed at `travel-planner-api/render.yaml` on the `dev`
branch. Create the service once:

1. Open <https://dashboard.render.com/blueprints/new>.
2. Select `LokmanKhodziri/travel-planner-api` and branch `dev`.
3. Use the `render.yaml` in the repository root.
4. Choose the Singapore region and the Free plan if prompted.
5. Fill the secret values when prompted. Copy the two Neon URLs from
   `.env.dev.local` in the workspace root:

| Variable | Value |
|---|---|
| `DATABASE_URL` | Neon `dev` pooled URL |
| `DATABASE_URL_UNPOOLED` | Optional; Neon `dev` direct URL if you want to be explicit |
| `RESEND_API_KEY` | Optional; leave empty to skip dev email |
| `GEOAPIFY_API_KEY` | Copy from the production service if maps are needed |
| `GOOGLE_MAPS_API_KEY` | Copy from production if needed |
| `AWS_*` | Copy from production, or use a separate dev bucket |
| `NEON_OBJECT_STORAGE_BUCKET` | `uploads` |

The blueprint configures:

- `NODE_ENV=development`
- `APP_VERSION=development`
- `API_URL=https://musafir-go-api-dev.onrender.com`
- `FRONTEND_URL=https://musafirgo-dev.lokmankhodziri.com`
- `CORS_ORIGINS=https://musafirgo-dev.lokmankhodziri.com`
- `COOKIE_SECURE=true`
- `ADMIN_EMAILS=admin123@travel.com`

Render builds with:

```text
npm ci && node scripts/check-db-env.mjs && npx prisma generate && npm run db:migrate && npm run build
```

If the first deploy fails on migrations after a previous incomplete attempt,
clear the failed rows on the **development database only**:

```bash
psql "$DATABASE_URL_UNPOOLED" -c \
  "delete from _prisma_migrations where finished_at is null or rolled_back_at is not null;"
```

Then redeploy. Never run that against production.

If the build stops with
`PrismaConfigEnvError: Cannot resolve environment variable: DATABASE_URL`, the
secret was not saved on the service. Open the Render service -> **Environment**
-> **Add Environment Variable** -> `DATABASE_URL` and paste the pooled Neon
`dev` URL from `.env.dev.local`, then redeploy.

If Render assigns a different hostname, update:

1. Vercel `API_PROXY_TARGET`
2. Render `API_URL`
3. Render `FRONTEND_URL` and `CORS_ORIGINS` if the web domain changes

Google/Facebook sign-in are intentionally unset in development. Use the dev
email account for testing. If social sign-in is needed, add the dev callback
URLs to each provider:

```text
https://musafir-go-api-dev.onrender.com/auth/google/callback
https://musafir-go-api-dev.onrender.com/auth/facebook/callback
```

## Test checklist

1. Sign in at https://musafirgo-dev.lokmankhodziri.com with the dev account.
2. Confirm `GET https://musafir-go-api-dev.onrender.com/health/ready` returns
   `ok: true`.
3. Create a trip, add an activity and check the API request goes to
   `/backend/*` on the dev web domain.
4. Confirm the request is not using the production API or database.
5. Run the automated suite before promoting:

```bash
cd travel-planner-web
npm run test:e2e
```

## Safety rules

- Never point `dev` at the production Neon branch.
- Never copy the production `JWT_SECRET` to development.
- Do not commit Neon URLs, Render secrets or Vercel tokens.
- Production promotion happens only through `dev` -> `v3` -> `main`.
- Keep OAuth, email and object-storage credentials scoped to development.
