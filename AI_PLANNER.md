# AI Itinerary Planner

The AI planner turns a short natural-language request into a structured,
editable itinerary. Nothing is written to the database until the traveler
approves a draft, and every AI-proposed change is reviewed before it is applied.

## What it does

| Action | Endpoint | Result |
| --- | --- | --- |
| Check availability | `GET /api/ai/status` | `{ configured, model }` |
| Clarify context (optional API) | `POST /api/ai/trip-clarify` | Detected details and questions; the UI uses a free fixed brief instead |
| Generate a draft | `POST /api/ai/trip-draft` | Title, dates, timezone, date ideas, activities and prayer/halal notes (one AI call) |
| Estimate a budget | `POST /api/ai/trip-draft/budget` | Optional tiered budget, day allocation, expenses and advice (one extra AI call) |
| Budget tiers | `GET /api/ai/budget-tiers` | Budget / Comfort / Luxury definitions |
| Create the trip | `POST /api/ai/trip-draft/apply` | Creates the trip, locations, activities, budget and expenses |
| Propose changes | `POST /api/ai/trips/:tripId/revise` | `add_activity`, `update_activity`, `delete_activity` operations |
| Apply changes | `POST /api/ai/trips/:tripId/revise/apply` | Applies only the approved operations |
| Suggest a budget | `POST /api/ai/trips/:tripId/expenses` | Budget and itemized expenses for an existing trip |
| Apply a budget | `POST /api/ai/trips/:tripId/expenses/apply` | Replaces the budget and adds new expenses |
| Scan a bill | `POST /api/ai/trips/:tripId/expenses/scan` | Reads a bill photo into title, amount, currency, date and category |
| Parse bill text | `POST /api/ai/trips/:tripId/expenses/parse-text` | Reads pasted bill text when the photo scanner is busy |
| Optimize a day | `POST /api/trips/:tripId/activities/optimize-day` | Reorders a day for the shortest route with travel times |
| Apply a route | `POST /api/trips/:tripId/activities/optimize-day/apply` | Saves the previewed order and times |

All routes require authentication. Revision routes require an editor role on the
trip. AI calls are limited to **10 requests per minute**.

## Call and cost budget

The default new-trip flow is **one AI call**:

1. The UI shows a free, fixed trip brief: prayer style, halal food, purpose,
   pace, budget style, travellers and notes.
2. The prompt, pasted plan and brief go into a single itinerary call.
3. A budget is optional. It is generated only when the traveler presses
   **Estimate budget** (one extra call).

The AI-generated clarify call was removed from the UI; the
`/api/ai/trip-clarify` endpoint remains for API users who want it.

Caching and call controls:

- Identical drafts, revisions, budgets, expense suggestions and bill scans are
  cached and single-flighted.
- TTLs: draft 30m, budget 15m, revision 10m, clarify 30m, bill scan 10m.
- Verified places are capped at 8, pasted context at 6,000 characters and
  vision attempts at 5 per scan.
- Successful calls log `AI usage` with scope, provider, model and token counts.

Typical usage per trip:

| Action | AI calls |
| --- | --- |
| New trip without a budget | **1** |
| New trip with a budget | **2** |
| AI edit | **1** (cached for the same instruction and itinerary) |
| AI budget on an existing trip | **1** (cached) |
| Bill photo | **1** (cached by image hash) |
| Bill text | **1** (cached) |

### Clarifying questions

The trip brief asks:

- **Prayer style**: pray on time, jamak/qasar while travelling, or mix.
- **Halal food**: strict halal, halal preferred, or no restriction.
- **Surau/mosque and Jummah**: whether the plan needs prayer stops.
- **Purpose and pace**: family, business, Umrah, honeymoon, relaxed or packed.
- **Anything else**: mobility, children, allergies, a must-see place.

Paste an itinerary from another AI and the assistant keeps its structure and
fills the gaps. The draft request accepts `context` and `answers`, so pasted
plans are preserved instead of restarted.

## Configuration

The provider is detected from whichever key is set. Only one is needed.

| Provider | Env var | Default model |
| --- | --- | --- |
| Google Gemini (free tier) | `GOOGLE_GENERATIVE_AI_API_KEY` | `gemini-3.1-flash-lite` |
| Groq (free tier, fast) | `GROQ_API_KEY` | `qwen/qwen3.8-27b` |
| Vercel AI Gateway | `AI_GATEWAY_API_KEY` | `anthropic/claude-haiku-5.5` |
| OpenAI | `OPENAI_API_KEY` | `gpt-4o-mini` |
| Anthropic | `ANTHROPIC_API_KEY` | `claude-haiku-4.5` |

Optional overrides:

```bash
AI_PROVIDER=google        # gateway | google | openai | groq | anthropic
AI_MODEL=gemini-3.1-flash-lite # any model supported by the provider
AI_VISION_MODEL=gemini-3.1-flash-lite # bill scanning; prefers a Google key
```

Bill scanning needs a vision-capable provider. Google Gemini is used when
`GOOGLE_GENERATIVE_AI_API_KEY` is set; OpenAI, Anthropic and the Gateway are
also supported. The image is sent to the provider and is **not stored** by
Musafir-Go. The scanner retries several vision models, and the expense form also
accepts pasted bill text so a busy vision provider never blocks expense entry.

If no provider is configured the API returns `503` and the UI shows a clear
"not configured" notice instead of failing silently.

### Google Gemini key

1. Open <https://aistudio.google.com/apikey>.
2. Create an API key. No credit card is required for the free tier.
3. Add it to the API environment as `GOOGLE_GENERATIVE_AI_API_KEY`.
4. Redeploy.

Gemini's free tier is capacity-constrained and can return `503` during peak
hours. The API tries several Gemini models in order and then returns a clear
"AI is busy" message. For a reliable free option, use Groq instead.

### Groq key

1. Open <https://console.groq.com/keys>.
2. Create a key. No credit card is required.
3. Add it as `GROQ_API_KEY` and set `AI_MODEL=qwen/qwen3.8-27b`.
4. Redeploy.

## Trip memory

Each trip stores `aiMemory` with the original request, the prayer and halal
notes, the clarification answers, and the last 8 adjustments. Revision and
budget prompts include this memory, so instructions such as "I prefer late
starts" or "strict halal" carry forward when the traveler comes back later.

## Timezones and sensible days

- The draft includes the destination IANA timezone. The API validates it with
  `Intl` and also derives a zone from geocoded coordinates with `tz-lookup`.
- A single mis-geocoded stop cannot decide the trip clock: the API takes the
  **majority zone across the stops**, falls back to the model timezone, and uses
  the inlier centroid for destination coordinates. `medianPoint` is the fallback
  when no destination coordinates exist.
- Times are stored as UTC after converting from the destination timezone, so an
  09:00 stop is really 09:00 locally. The planner groups and formats in the trip
  timezone, not the viewer's device timezone.
- The itinerary is clamped to **07:00–22:30 local time**, sorted, and overlaps
  are removed. Fajr/sunrise experiences may start at 04:30.
- Existing trips can be backfilled with `scripts/backfill-trip-timezones.ts`.

## Budget tiers and day allocation

The budget is a costed plan, not just a total.

| Tier | Transport | Stays | Food | Activities |
| --- | --- | --- | --- | --- |
| **Budget** | Public transport, walking and short Grab/Gojek rides; up to 1-2 budget flights | Hostels, guesthouses, 2-3 star | Halal street food, local eateries, groceries | Free or low-cost attractions, one paid highlight |
| **Comfort** | Metro/taxi mix; rental car, high-speed rail or domestic flights where sensible | 4-star hotels or boutique stays | Mid-range halal restaurants, a few nice dinners | Paid attractions, a guided tour, one special experience |
| **Luxury** | Private drivers, premium transfers, business-class flights | 5-star hotels or villas | Fine dining and premium halal restaurants | Private tours and premium experiences |

- The traveller can set a **hard total cap** or a **per-day cap**; per-day is multiplied by the trip days.
- The AI returns category budgets and itemized expenses. The API then splits the cap across days using activity load and the expenses on each day, and both category and day totals are scaled to the cap.
- If the cap is below a realistic estimate, the response includes warnings and concrete trade-offs (public transport, free attractions, cheaper halal meals, a shorter day trip) instead of silently overspending.
- The trip budget modal shows tier definitions, total, per-day allocation, warnings, suggestions and expenses before applying.
- Budget generation stays **one AI call** and is optional.

## Planner quality (Wanderlog-inspired)

- **Verified place catalogue**: when the destination is known, the API pulls
  nearby attractions, halal leads and mosques from the Places provider and turns
  them into `VerifiedPlace` records with the real `placeId`, coordinates,
  category, rating, opening hours and a halal provenance field.
- **IDs, not names**: the prompt lists each place as `[placeId] name | address`.
  The model must return one of those IDs for attractions, food and mosques.
  After generation, IDs are linked back to the catalogue; invented IDs are
  cleared. Generic stops such as “Museum Visit” or “Breakfast (Halal)” are
  grounded in the closest verified place of the same kind by name/category
  keywords, without reusing a place.
- **Destination is required**: the UI asks for a destination before generating.
  Legacy clients that omit it are grounded from the model destination after
  generation, but the preferred path is an explicit destination.
- **Complete dates**: if the model omits a date, focused day calls fill the gap
  using the same catalogue and prayer rows. Titles are normalised to the real
  trip length; a partial plan cannot masquerade as a complete one.
- **Provider limits**: Groq's free tier caps input + output at 8k tokens per
  minute. Drafts use 2-3 main activities and at most 4 entries per day, a
  smaller completion budget, and fall back to Gemini when configured; missing
  days are filled with small day calls instead of retrying the whole itinerary.
- **Halal is separate**: a keyword search for "halal" produces
  `halalStatus: "reported"`, never `"certified"`. Google Places does not certify
  halal, so certification must come from a trusted source.
- **Coordinates on activities**: applying a draft sets activity latitude and
  longitude from the verified place, so travel times and map pins work.
- **Exact prayer times**: when dates are selected, Aladhan prayer times for the
  destination are included in the prompt and applied deterministically after
  generation.
- **Route optimizer**: each day can be reordered with a nearest-neighbour +
  2-opt route, real travel estimates and a preview before applying. Start and
  end stops can be fixed.
- **Travel gaps**: the planner shows time and distance between stops and can add
  travel buffers to the schedule.
- **Opening hours**: recommended places are checked against the selected day
  before they are added.
- **Sane timeline**: 07:00–22:30 local, sorted, duplicate dates merged, no
  overlapping stops.

## Validation and repair

The API runs a deterministic validator after generation and again before apply.

| Code | Severity | Meaning |
| --- | --- | --- |
| `INVALID_DATE` | error | A day is outside the trip or duplicated |
| `INVALID_TIME` | error | Missing or reversed start/end time |
| `ACTIVITY_OVERLAP` | error | Two stops overlap |
| `TRAVEL_TIME_CONFLICT` | error | The gap is shorter than the real travel time + buffer |
| `PLACE_NOT_VERIFIED` | error/warning | An invalid catalogue ID (error) or a free-text stop (warning) |
| `OUTSIDE_OPENING_HOURS` | warning | The known opening hours do not cover the stop |
| `PRAYER_CONFLICT` | warning | A stop overlaps a calculated prayer window |
| `JUMMAH_CONFLICT` | error/warning | Friday has no Jummah (error) or a stop overlaps it (warning) |
| `MISSING_RETURN_JOURNEY` | warning | The last day does not end with a departure/return leg |

- The draft response includes `validation: { valid, errors, warnings, stats }`.
- The web modal shows the first six issues, the verified-place count, and
  disables **Create this trip** while errors remain.
- Before saving, the API re-runs the checks. Critical errors return `422` with
  the validation report; warnings do not block.
- A plan with a verified catalogue but **no verified stops** is an error, so an
  entirely ungrounded itinerary cannot be saved.
- Missing dates inside the trip range are errors. The API tries focused day
  calls before returning the draft.
- A deterministic repair pass keeps prayer blocks anchored, moves other stops
  out of prayer windows, and inserts a 15-minute transfer gap before the
  validator runs. The AI repair loop is the next layer.
- Date suggestions are filtered to the future and to the same trip length.

## Safety rules

- Model output is validated with zod before it is trusted.
- Dates must be valid, ordered, and no longer than 21 days.
- Times must be valid 24-hour `HH:MM`; end time must be after start time.
- Revision operations may only reference activity IDs from the same trip.
- Added or moved activities must stay inside the trip dates.
- Locations, expenses, photos and sharing settings are never touched by an
  itinerary revision.
- Budget suggestions are estimates, not confirmed prices.
- Applying a budget replaces the existing trip budget and skips duplicate
  expenses.
- Bill images are processed in memory and are not stored.
- The model is told not to invent bookings, coordinates or place IDs.
- Applying a draft re-runs the deterministic validator; critical errors are
  rejected even if the client was edited.
- Halal status is never inferred from a Google Places keyword result as
  certified.

## Tests

```bash
# API schema, validator, catalogue, prayer and revision tests
cd travel-planner-api && npm test        # 130 tests

# Web planner and timezone tests
cd travel-planner-web && npm test        # 24 tests

# End-to-end draft + revision flow (no AI key needed; the draft is supplied)
cd travel-planner-web && npx playwright test e2e/ai-planner.spec.ts
```

## Files

- `travel-planner-api/src/lib/ai-schemas.ts` – zod schemas and types
- `travel-planner-api/src/lib/place-catalogue.ts` – verified places, IDs, halal provenance
- `travel-planner-api/src/lib/itinerary-validator.ts` – deterministic validation codes
- `travel-planner-api/src/lib/ai-prayer.ts` – Jummah, prayer alignment and overlap repair
- `travel-planner-api/src/services/ai-planner.ts` – generation, apply and provider selection
- `travel-planner-api/src/routes/ai.ts` – authenticated routes and rate limit
- `travel-planner-web/components/ai-trip-planner.tsx` – new-trip planner modal
- `travel-planner-web/components/ai-itinerary-assistant.tsx` – trip revision modal
- `travel-planner-web/components/ai-expense-assistant.tsx` – trip budget modal
- `travel-planner-web/lib/image-compress.ts` – bill photo downscaling
- `travel-planner-api/scripts/backfill-trip-timezones.ts` – timezone backfill
