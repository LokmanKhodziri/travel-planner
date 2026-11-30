# Musafir-Go

A production-shaped travel planner for Muslim travellers: day-by-day planning,
prayer times, mosques and Halal places, role-based sharing, group expenses,
offline-first edits, booking import and downloadable offline map regions that
survive a reload. New users can start with a guided first-run screen or a
one-click sample trip. A trip can be planned without dates and moved onto real
dates later, keep multiple candidate date windows with a target fare and airline,
and switch between them. Beta
feedback is captured in-app and lands in the admin inbox.

**Live:** https://musafirgo.vercel.app  
**Android:** Play Store TWA wrapper in [`android/`](./android/README.md)

| Document | What it covers |
|---|---|
| [`CASE_STUDY.md`](./CASE_STUDY.md) | Architecture, hard problems and production lessons |
| [`DEMO.md`](./DEMO.md) | A 6–8 minute walkthrough script |
| [`DEPLOYMENT.md`](./DEPLOYMENT.md) | Environments, migrations, health checks and release steps |
| [`improvementplan.md`](./improvementplan.md) | The backlog and what shipped |
| [`PLAY_STORE.md`](./PLAY_STORE.md) | Android Trusted Web Activity, signing, store listing and release checklist |

## Stack

- **Web:** Next.js App Router, React 19, Tailwind, MapLibre, PWA
- **API:** Express, Prisma 7, Zod, Passport
- **Data:** Neon Postgres, Neon Object Storage
- **Deploy:** Vercel (web) + Render (API), GitHub Actions CI

## Workspace layout

```text
travel-planner/
├── travel-planner-web/   # Next.js PWA
├── travel-planner-api/   # Express + Prisma API
├── DEPLOYMENT.md
├── CASE_STUDY.md
└── DEMO.md
```

Both apps have their own README with local setup instructions.
