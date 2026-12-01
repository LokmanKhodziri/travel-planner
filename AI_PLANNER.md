# AI Itinerary Planner

The AI planner turns a short natural-language request into a structured,
editable itinerary. Nothing is written to the database until the traveler
approves a draft, and every AI-proposed change is reviewed before it is applied.

## What it does

| Action | Endpoint | Result |
| --- | --- | --- |
| Check availability | `GET /api/ai/status` | `{ configured, model }` |
| Clarify context | `POST /api/ai/trip-clarify` | Detected details and questions about prayer, halal food and pace |
| Generate a draft | `POST /api/ai/trip-draft` | Title, dates, timezone, date ideas, activities, prayer/halal notes, budget and expenses |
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

## Clarifying questions

The new-trip wizard asks before planning:

- **Prayer style**: pray on time, jamak/qasar while travelling, or mix.
- **Halal food**: strict halal, halal preferred, or no restriction.
- **Surau/mosque and Jummah**: whether the plan needs prayer stops or a specific mosque.
- **Purpose and pace**: family, business, Umrah, honeymoon, relaxed or packed.
- **Anything else**: mobility, children, allergies, a must-see place.

Paste an itinerary from another AI and the assistant keeps its structure, detects
what is already known, and asks only for the gaps. The draft request accepts
`context` and `answers`, so pasted plans are preserved instead of restarted.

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

- The draft includes the destination IANA timezone. The API also derives it from
  geocoded coordinates with `tz-lookup`.
- Times are stored as UTC after converting from the destination timezone, so an
  09:00 stop is really 09:00 locally.
- The itinerary is clamped to **07:00–22:30 local time**, sorted, and overlaps
  are removed. Fajr/sunrise experiences may start at 04:30.
- Existing trips can be backfilled with `scripts/backfill-trip-timezones.ts`.

## Planner quality (Wanderlog-inspired)

- **Verified places**: when the destination is known, the API pulls nearby
  attractions, halal restaurants and mosques from the Places provider and gives
  them to the model. The model is told to prefer those real names and addresses.
- **Exact prayer times**: when dates are selected, Aladhan prayer times for the
  destination are included in the prompt, so Dhuhr/Asr/Maghrib/Isha breaks land
  at the right local times.
- **Route optimizer**: each day can be reordered with a nearest-neighbour +
  2-opt route, real travel estimates and a preview before applying. Start and
  end stops can be fixed.
- **Travel gaps**: the planner shows time and distance between stops and can add
  travel buffers to the schedule.
- **Opening hours**: recommended places are checked against the selected day
  before they are added.
- **Sane timeline**: 07:00–22:30 local, sorted, duplicate dates merged, no
  overlapping stops.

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
- The model is told not to invent bookings or precise coordinates.

## Tests

```bash
# API schema and revision tests
cd travel-planner-api && npm test

# End-to-end draft + revision flow (no AI key needed; the draft is supplied)
cd travel-planner-web && npx playwright test e2e/ai-planner.spec.ts
```

## Files

- `travel-planner-api/src/lib/ai-schemas.ts` – zod schemas and types
- `travel-planner-api/src/services/ai-planner.ts` – generation, apply and provider selection
- `travel-planner-api/src/routes/ai.ts` – authenticated routes and rate limit
- `travel-planner-web/components/ai-trip-planner.tsx` – new-trip planner modal
- `travel-planner-web/components/ai-itinerary-assistant.tsx` – trip revision modal
- `travel-planner-web/components/ai-expense-assistant.tsx` – trip budget modal
- `travel-planner-web/lib/image-compress.ts` – bill photo downscaling
- `travel-planner-api/scripts/backfill-trip-timezones.ts` – timezone backfill
