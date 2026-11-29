# Musafir-Go UI revamp plan

Status: **Phase 1 in progress** · Last updated: 2026-11-27

## Goal

Make the app feel like one product on both phone and desktop: consistent spacing,
typography, colours and actions, with the "today" experience reachable in one tap.

## Principles

1. **Phone-first for the trip day** — next stop, next prayer, nearby Halal/mosque,
   spend vs budget should be one tap away.
2. **One primary action per screen** — avoid black/blue/outline buttons competing.
3. **Fewer visual styles** — one card style, one form field style, one section header.
4. **Calm over dense** — the planner can be detailed, but supporting screens should breathe.
5. **Accessible by default** — focus rings, readable contrast, 44px touch targets.

## Phase 1 — foundation (done in this pass)

- [x] Blue primary colour token and consistent default button
- [x] `PageHeader` component for top-level screens
- [x] Mobile bottom navigation: Dashboard / Trips / Globe / Profile
- [x] Safe bottom padding so fixed navigation never covers content
- [x] Shared form-field utility classes
- [x] Compact mobile trip stats and wrapped trip tabs
- [x] Planner: natural page scrolling on phones instead of a nested scroll box
- [x] Landing page rebuilt around prayer/Halal/mobile/FX differentiators

## Phase 2 — screens

- [x] Dashboard: shared header and compact today card
- [x] Trips list: consistent header/action
- [x] Profile: shared header
- [x] Trip detail: compact mobile actions and tighter date header
- [x] Planner: natural page scrolling on phones
- [x] Planner: readability pass on activity micro-text
- [x] Expenses: shared form fields and clearer conversion states
- [x] Nearby: simplify mode picker on small screens
- [x] Globe: group controls and collapsible destination panel on mobile
- [x] Admin: responsive table containment on mobile
- [x] New-trip covers generated through a server-side Geoapify proxy (no Google dependency)
- [x] Planner: readability pass on activity micro-text

## Phase 3 — polish

- [x] Skeleton loaders for dashboard, trips, trip detail, globe and profile
- [x] Shared empty/no-expense states
- [x] Skip link, focus-visible styles and mobile nav ARIA state
- [x] Prefers-reduced-motion handling for page motion and globe auto-spin
- [x] Dark mode with system preference + manual toggle
- [x] Screenshot regression pass at 390px, 768px and 1440px

## Success checks

- No horizontal overflow at 390px.
- Primary action is obvious on every page.
- Today view, nearby, prayer and expenses are reachable in one tap on mobile.
- Same spacing scale and card radius across pages.
- Build, lint and browser smoke tests pass.

## Phase 4 — Profile and Globe revamp

- [x] Profile hero with avatar, verification state, home base and member since
- [x] Four-stat overview strip (trips, upcoming, activities, places)
- [x] Account details, Security, Explore shortcuts and Danger zone reorganised
- [x] Compact avatar upload control
- [x] Globe hero with trip/stop/country/distance stats
- [x] Cleaner primary actions and view toggles (routes, labels, countries, day/night)
- [x] Globe overlays, selected-trip pill and polished destination list
- [x] Desktop, mobile and dark-mode visual pass
