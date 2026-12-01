# AI Itinerary Planner

The AI planner turns a short natural-language request into a structured,
editable itinerary. Nothing is written to the database until the traveler
approves a draft, and every AI-proposed change is reviewed before it is applied.

## What it does

| Action | Endpoint | Result |
| --- | --- | --- |
| Check availability | `GET /api/ai/status` | `{ configured, model }` |
| Generate a draft | `POST /api/ai/trip-draft` | Title, dates, date ideas and day-by-day activities |
| Create the trip | `POST /api/ai/trip-draft/apply` | Creates the trip, locations and activities from an approved draft |
| Propose changes | `POST /api/ai/trips/:tripId/revise` | `add_activity`, `update_activity`, `delete_activity` operations |
| Apply changes | `POST /api/ai/trips/:tripId/revise/apply` | Applies only the approved operations |

All routes require authentication. Revision routes require an editor role on the
trip. AI calls are limited to **10 requests per minute**.

## Configuration

The provider is detected from whichever key is set. Only one is needed.

| Provider | Env var | Default model |
| --- | --- | --- |
| Google Gemini (free tier) | `GOOGLE_GENERATIVE_AI_API_KEY` | `gemini-3.1-flash-lite-preview` |
| Groq (free tier, fast) | `GROQ_API_KEY` | `openai/gpt-oss-20b` |
| Vercel AI Gateway | `AI_GATEWAY_API_KEY` | `anthropic/claude-haiku-5.5` |
| OpenAI | `OPENAI_API_KEY` | `gpt-4o-mini` |
| Anthropic | `ANTHROPIC_API_KEY` | `claude-haiku-4.5` |

Optional overrides:

```bash
AI_PROVIDER=google        # gateway | google | openai | groq | anthropic
AI_MODEL=gemini-3.1-flash-lite-preview # any model supported by the provider
```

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
3. Add it as `GROQ_API_KEY` and set `AI_MODEL=openai/gpt-oss-20b`.
4. Redeploy.

## Safety rules

- Model output is validated with zod before it is trusted.
- Dates must be valid, ordered, and no longer than 21 days.
- Times must be valid 24-hour `HH:MM`; end time must be after start time.
- Revision operations may only reference activity IDs from the same trip.
- Added or moved activities must stay inside the trip dates.
- Locations, expenses, photos and sharing settings are never touched by a
  revision.
- The model is told not to invent prices or precise coordinates.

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
