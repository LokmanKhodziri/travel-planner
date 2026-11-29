# Musafir-Go features & monetization plan

Product direction for later. This is **not** the engineering backlog — see [improvementplan.md](./improvementplan.md) for infra and schema work.

Last updated: 2026-08-28

---

## Positioning

Musafir-Go is a **Muslim-friendly travel planner**, not a generic itinerary app.

Wanderlog, Google, and ChatGPT already cover “plan my trip.” The edge is **prayer times on the timeline + nearby mosques + Halal + budget in one place**.

Generic “AI, write me a 7-day itinerary” is out of scope as a headline feature. ChatGPT already does it; it also burns LLM + Google Places quota.

---

## Launch reality

Shipping the current web app publicly will not produce a real user base by itself.

- Travel is a **group** activity. Today a trip is 1:1 with `Trip.userId`. No sharing.
- The trip happens on a **phone**. The planner is still a desktop-style web UI.
- Nobody will find it without distribution (communities, WhatsApp, mosque/travel groups).
- Nearby / recommendations / travel times hit Google. Unpaid growth can lose money.

**Soft launch:** private beta to 20–50 Muslim travelers (Umrah, family holidays, students going home). Measure whether they open the app **during** the trip, not only while planning.

---

## Mobile

Do **not** build native iOS + Android until sharing and a usable phone “today” view exist.

Order:

1. Make the web app excellent in a phone browser.
2. PWA / offline itinerary ([improvementplan.md](./improvementplan.md) item 10) — today’s plan, next prayer, nearest mosque/Halal without wifi.
3. Native later (Capacitor or a thin client on the same API) only if people keep opening it during trips.

The mobile product that matters is **today’s trip**: next activity, next prayer, nearest mosque, nearest Halal, spend vs budget.

---

## Monetization (ranked)

1. **Paid shared itinerary** (this file — primary SaaS bet). Charge per trip when the owner invites people.
2. **Affiliates** — Halal-friendly hotels, activities, flights (Booking, HalalBooking, GetYourGuide, Skyscanner). Free users can still earn commission.
3. **B2B later** — white-label for Umrah / Muslim tour agencies ($50–200/month). Needs sharing + roles first.
4. **Niche AI later** — paid add-on: prayer-aware day fill, Halal routing, family constraints. Not a ChatGPT wrapper.
5. **Unlimited-trips subscription later** — power users and agencies only. Not the launch price.

Skip for launch: display ads, charging for prayer times / mosque / Halal search, operating our own hotel marketplace.

---

## Paid product: shared itinerary

**Model:** pay **per itinerary**, not per user per month.

Families plan 1–2 trips a year. A monthly subscription will be cancelled in the off-season. They already spend thousands on the trip; a one-time fee on the shared plan is the natural checkout.

### Who pays

| Person | Pays? |
|---|---|
| Trip **owner** | Yes — once, when they invite people |
| Spouse / organizer | No (unless they are the owner) |
| Guests (family, friends) | **Never** |

Do not charge per seat. Unlimited invitees. Guests open a link, see the plan, suggest, comment — **no credit card**. That is how the product spreads.

### When they pay

The paywall is **Share this trip**, not **Create a trip**.

```
Create trip (free) → plan days, prayer, Halal, budget (free, solo)
        ↓
Tap “Invite family”
        ↓
Pay once for this itinerary
        ↓
WhatsApp / link invite (guests free)
        ↓
Guests see plan + budget, suggest, comment, log expenses they paid
```

Give **1 free shared trip** (or a short trial share) in beta so a family feels the product before paying.

### Two modes

| | Solo (free) | Shared itinerary (paid) |
|---|---|---|
| Who | Only the owner | Owner + invited people |
| Plan | Owner edits everything | Everyone **sees** the live plan |
| Ideas | — | Guests **suggest**; owner accepts or declines |
| Money | Owner-only budget | Everyone **sees** spend vs budget; anyone can log “I paid for lunch” |
| Talk | — | Notes / comments on a **day** or an **activity** |
| After the trip | Stays the owner’s | Stays **viewable forever** (do not lock it away) |

### Roles (keep to three)

| Role | Can do |
|---|---|
| **Owner** | Pays, full edit, accept/decline suggestions, set budget limits, manage members |
| **Organizer** (optional) | Same as owner except billing. For “husband paid, wife plans.” |
| **Guest** | View plan, suggest changes, comment, add an expense they personally paid |

Do **not** let every guest full-edit the timeline. Six people dragging activities will delete the museum. Suggestions + notes is the paid collaboration model. Full edit is only owner / organizer.

### Pricing shape (not final numbers)

- One price per shared itinerary, independent of trip length at first (weekend vs 10 days).
- Range to test: about **RM 19–39** or **$5–12** per trip.
- Invite unlimited people.
- After trip dates end: **read-only forever** (photos, “what did we spend,” copy for next year). Collaboration can freeze; access must not.
- Cloning a past trip into a new shared trip = new payment. Fair.

A yearly “unlimited shared trips” SKU can exist later for frequent travelers and agencies. Launch with pay-per-itinerary only.

### Invite

WhatsApp (and a copyable link) matters more than email for this audience. A guest on a phone should understand **today’s plan + next prayer + budget** without the desktop planner.

Guests should ideally get in with a light account (or magic link), not a full desktop signup wall.

---

## What we are not doing (paid product)

- Monthly subscription as the **main** product.
- Charging guests or charging per invite.
- Charging for prayer times, mosques, or Halal search (keep those free on solo trips).
- Everyone-is-an-editor as the shared mode.
- Expiring access when the trip dates pass.
- Leading the homepage with generic AI itinerary generation.

---

## Build order (product)

Engineering prerequisites live in [improvementplan.md](./improvementplan.md): data-model hardening (item 4, including `TripMember`), trip sharing with roles (item 6), optimistic locking (item 7).

Product slices, in order:

1. **Invite link + view-only members** — owner shares, guests see the itinerary (even before checkout, in beta).
2. **Notes on a day / activity** — group discussion attached to the plan, not a second WhatsApp thread.
3. **Suggestions inbox** — guest proposes a change; owner accepts → it becomes a real activity.
4. **Shared expenses** — everyone sees budget; guests can add what they paid; owner still sets limits.
5. **Checkout** — pay to unlock share on that itinerary (after a family has used 1–2 of the slices above for free).
6. **Phone “today” view + PWA** — so the paid trip is used during travel, not only during planning.
7. **Affiliates** on hotels / activities (can start earlier if a partner is ready).
8. **Niche AI add-on** and **agency white-label** — after sharing is real.

Do not build native apps or generic AI trip generation before items 1–5.

---

## Why this can work

- One paid trip can bring 4–8 people into the app. Next year someone else may be the owner who pays.
- Google Maps cost sits on a **paid** trip, not on ten free lurkers.
- The missing product (sharing, suggestions, notes, visible budget) is also what makes the app worth using for families.

---

## Open questions (revisit before building checkout)

- Exact price (RM vs USD, one tier vs “weekend / week”).
- Whether organizer is in v1 or owner-only at first.
- Guest without an account vs must-sign-in.
- Who can see the full budget (all guests vs owner + organizer only).
- Refunds if the trip is cancelled.
- Payment provider (Stripe, Billplz, ToyyibPay, etc.) for MY vs international.
