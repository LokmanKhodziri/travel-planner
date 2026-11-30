# Musafir-Go — design language

**The Intentional Journey.** A warm, editorial travel journal for Muslim
travellers: parchment, ink, emerald and saffron; a serif voice; a mihrab arch;
and a day timeline where prayer is a first-class stop.

---

## Research: what the category gets right

| Product | What it does well | Where it leaves a gap |
|---|---|---|
| **Wanderlog** | Extremely legible itinerary UI, map-first planning, visual place cards, strong information density | A generic Western travel aesthetic; prayer, Halal and mosque context do not exist |
| **Polarsteps** | Emotional, photo-led storytelling; the trip feels like a memory, not a spreadsheet | Tracking and reliving, not planning the next day; no prayer or dietary layer |
| **Roadtrippers** | A clear route-first promise and confident visual identity | Built around the road and attractions; not built around a day of salah |
| **TripIt** | Zero-friction booking consolidation | Deliberately utilitarian; no emotional or cultural identity |
| **HalalTrip** | Trustworthy Muslim utility: prayer times, Qibla, mosques, Halal food | Utility-first presentation; planning and budgets feel secondary |

### The gap

The category splits into two camps:

1. **Beautiful general planners** (Wanderlog, Polarsteps, Roadtrippers) that
   make travel feel inspiring but treat faith, prayer and Halal food as
   invisible.
2. **Muslim utility apps** (HalalTrip) that solve the prayer and Halal job but
   look like reference tools, not somewhere you want to plan a honeymoon.

No product combines an **editorial, aspirational travel identity** with
**prayer-aware, Halal-aware planning** as the core interface. That is the gap
Musafir-Go takes.

---

## The idea

> Most planners stop at the itinerary. Your day does not.

The interface is built around the shape of a real travel day:

- a vertical, time-ordered timeline
- prayer shown inline with the same weight as an activity
- Halal food and mosques surfaced at the moment they matter
- money and travel time treated as part of the plan, not a separate report

The emotional register is a well-made travel journal — not a SaaS dashboard.

---

## Visual system

### Palette

| Token | Light | Dark | Role |
|---|---|---|---|
| `--paper` | `#f7f1e6` | `#0b1411` | Page canvas |
| `--surface` | `#fffcf6` | `#12201a` | Cards and panels |
| `--ink` | `#17241f` | `#f2ede1` | Primary text |
| `--ink-soft` | `#55645c` | `#b7c3bb` | Secondary text |
| `--emerald` | `#0f5b47` | `#63d6ae` | Primary action and emphasis |
| `--emerald-deep` | `#0a3d30` | `#0e3d30` | Brand panels that stay dark in both themes |
| `--saffron` | `#c98a2e` | `#e9b65c` | Accent, prayer markers, small rules |
| `--clay` | `#a84e34` | `#e07a5a` | Destructive actions |

Tailwind's `blue`, `sky`, `emerald`, `teal`, `amber`, `violet` and `gray`
scales are remapped to this palette, so existing surfaces inherit the identity
without one-off overrides.

### Type

- **Fraunces** — display headings, trip titles, numbers. Soft, editorial,
  slightly literary.
- **Manrope** — UI, body, labels. Neutral and highly legible at small sizes.
- Headings use tight tracking; eyebrows use wide uppercase tracking.

### Shape and material

- **The arch** (`.arch`, `.arch-sm`) is the signature: hero photography,
  destination cards, and the avatar frame. It references a mihrab without
  literal religious iconography.
- Hairline borders, warm shadows, and a subtle paper grain replace blue glows
  and heavy drop shadows.
- Primary buttons are pills; outline buttons are quiet, not competing.
- The lattice pattern is reserved for deep-emerald brand panels.

### Motion

- Short, restrained hover lifts on cards.
- A saffron rule/underline marks active navigation.
- All motion respects `prefers-reduced-motion`.

---

## Where it lives

| Surface | Expression |
|---|---|
| Landing | Serif hero, arch photography, inline prayer timeline, arched destination cards |
| Navbar | Transparent parchment, serif wordmark, saffron active underline |
| Dashboard | "Assalamu alaikum" brand panel with journey stats, photo-led recent trips, and a first-run guide with a sample trip |
| Trip list | Full-bleed covers, editorial titles, day badge, quiet actions |
| Trip detail | Cinematic cover with serif title, pill actions, pill tabs, editorial overview and a day-by-day summary; draft trips show a Set dates action instead of calendar dates; the overview keeps candidate date windows with fare and airline notes |
| Globe | Deep-emerald hero, warm route arcs, editorial sidebar and warm map controls |
| Login | Split editorial panel with an arch photo and a prayer chip |
| Account flows | Shared auth shell with a serif title, icon tile and paper grain |
| Admin | Editorial header, quiet nav, serif section titles, stat numbers and a feedback inbox |
| Profile | Beta feedback card and a shared feedback dialog with a success state |
| Legal | A 3xl reading column with serif section headings |
| Mobile | Parchment tab bar with a saffron active indicator |
| Print | Light, ink-on-paper itinerary with no navigation or actions |
| Errors / empty | Arch icon, serif headline and a calm next action |

Reusable primitives in `app/globals.css`: `.font-display`, `.eyebrow`,
`.editorial-card`, `.arch`, `.arch-sm`, `.paper-grain`, `.pattern-lattice`,
`.text-balance`.

### Workspace

The trip page is the product's home. The cover carries the trip title like a
magazine spread; actions stay quiet pills; tabs use the primary emerald; and
the overview pairs trip facts and notes with a day-by-day summary card. The
planner, expenses, prayer, nearby and map panels inherit the same warm palette
rather than reverting to blue SaaS chrome. Activity cards use a serif title, a
single action row and a soft emerald rail; expenses use serif amounts and
category chips; the mobile day selector is a 2×2 grid so no day is hidden.

---

## Rules for new work

1. **Start from the day.** If a feature does not help the traveller answer
   "what is next, when do I pray, what can I eat, what is left to spend?", it
   is secondary.
2. **Use tokens, not raw blue.** Prefer `bg-card`, `text-foreground`,
   `text-muted-foreground`, `border-border`, `bg-primary`, `text-saffron`.
3. **One accent per surface.** Emerald carries action; saffron marks the
   sacred/attention moment; clay is destructive only.
4. **Photography is editorial.** Use full-bleed or arched images with a dark
   ink gradient; never place body text directly on a busy photo.
5. **Dark mode is its own composition.** Brand panels stay deep emerald; do not
   invert them to mint. Test both themes before shipping.
6. **Accessibility is part of the look.** Body text meets WCAG AA; the axe
   audit must stay clean.

---

## Verification

- `npx tsc --noEmit` — pass
- `npm run lint` — 0 errors (3 pre-existing navigation warnings)
- `npm run build` — pass
- Playwright E2E — 10/10
- axe audit — landing (light + dark), login, dashboard and trip pages: no
  serious or critical WCAG 2.1 AA issues
