# Analytics recommendations

## Recommended pair

### Vercel Analytics
Already installed and mounted in `app/layout.tsx`.

- Pageviews and referrers
- Web Vitals on Vercel
- Simple, privacy-friendly, no extra script vendor for basic traffic
- Included with the Vercel project; check the Hobby usage limits

### PostHog Cloud — free tier
Implemented behind `NEXT_PUBLIC_POSTHOG_KEY`.

- Product events and funnels: signup, trip creation, share links, expenses, suggestions
- Session replay, surveys and feature flags are available but **disabled here**
- Generous free tier; verify current event/replay limits before launch

This combination gives you traffic numbers from Vercel and product behaviour from PostHog without paying for both.

## Alternatives

| Tool | Free option | Best for | Trade-off |
|---|---|---|---|
| **Microsoft Clarity** | Free | Heatmaps and session recordings | Less useful for product funnels; recordings need masking |
| **Umami** | Self-host free; cloud free tier | Simple, privacy-friendly traffic analytics | Fewer product analytics features |
| **Google Analytics 4** | Free | Broad reporting and ads integration | Complex UI, consent-heavy, weaker product events |
| **Plausible / Simple Analytics** | Paid | Clean privacy-first dashboards | No meaningful free tier |
| **OpenPanel** | Open-source/self-host | PostHog-style product analytics | You operate it |
| **Vercel Analytics only** | Included | Pageviews and Web Vitals | No funnels or custom product events |

## Current implementation

- `NEXT_PUBLIC_POSTHOG_KEY` enables PostHog; empty = disabled.
- `NEXT_PUBLIC_POSTHOG_HOST` defaults to US; use `https://eu.i.posthog.com` for EU.
- Autocapture and session recording are off.
- `respect_dnt` is on.
- Events are PII-free. Trip titles, notes, emails, messages and URLs are never sent.
- Vercel Analytics receives the same `trackEvent` calls through its own wrapper.

## Recommended event set

- `login_completed`
- `signup_completed`
- `trip_created`
- `share_link_created`
- `expense_created`
- `guest_suggestion_created`
- `traveler_followed`
- `booking_imported`
- `calendar_imported`
- `offline_map_downloaded`
- `feedback_sent`

## Privacy note

If you target EU/UK users, add a consent banner before enabling PostHog and
document the legal basis. PostHog can also be run with `persistence: "memory"`
if you want to avoid persistent identifiers.
