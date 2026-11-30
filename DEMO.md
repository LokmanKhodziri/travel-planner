# Musafir-Go — demo script

A 6–8 minute walkthrough for a video or live demo. Record at desktop width first,
then repeat one flow at mobile width to show the responsive layout.

---

## Before recording

- [ ] Production is healthy: `GET /health/ready` and `/api/health`
- [ ] Signed in as the admin demo account
- [ ] A trip with several locations and activities exists
- [ ] Browser devtools → Application → Local Storage is clear
- [ ] Zoom is 100%; hide bookmarks
- [ ] Have a second browser profile or incognito window ready for the guest/viewer

---

## 1. The hook (20s)

> “Most trip planners give you a list. Musafir-Go gives you a day that actually
> works: prayer times, travel time, a shared plan, and edits that survive a bad
> signal.”

Show the dashboard and open **Osaka & Nara: Street Food and Deer Parks**.
For a new account, point out the **Start here** guide and the **Explore a sample trip** button. Use the speech-bubble icon in the header to send a feedback note, then show it in **Admin → Feedback**.

---

## 2. The plan (60s)

1. Land on **Overview** — dates, destinations, daily summary.
2. Open **Planner** — day tabs, timeline, travel gaps, prayer times.
   Optional: show a **draft trip** — plan the days before the dates, save a couple of **date options** with target fares, then apply one and watch the plan move.
3. Drag an activity to a new slot; point out the updated times.
4. Open **Nearby** — mosques and Halal places around the trip.
5. Open **Map** — the route on MapLibre. Optional: **Download map** for offline use, then switch the browser offline and reopen the map.
6. Optional: click **Import .ics** to bring an existing calendar into the planner.
7. Optional: click **Import booking**, paste a flight or hotel confirmation, review the parsed stops, and add them.

Line to land:

> “The planner is not a text box. It understands time, distance and prayer.”

---

## 3. Sharing and roles (90s)

1. Click **Members**.
2. Invite the second account as **Viewer**.
3. In the second browser, sign in and open the same trip.
   - Show **View only**
   - No Add Location, Share, Delete, Planner or Expenses
   - Locations are read-only
4. Back as owner, change the role to **Editor**.
5. Reload the second browser.
   - Show **Editor access**, Add Location and Planner
   - Share and Delete are still owner-only
6. As the viewer/editor, click **Members → Leave**.

Line:

> “A link is not collaboration. Roles are enforced on the server, not just
> hidden in the UI.”

---

## 4. Offline-first (90s)

1. Stay on the trip, open **Planner**.
2. DevTools → Network → **Offline**.
3. Add an activity: “Coffee at the market”.
   - It appears immediately.
   - The banner shows **1 change saved on this device**.
4. Open **Expenses**, add “Taxi to Namba”, 18.
   - Banner shows **2 changes**.
5. Set **Online**.
6. Show the banner switch to **Syncing…** then disappear.
7. Reload and show both rows are still there.

Line:

> “The edit is local first. The queue is idempotent, so a retry cannot create a
> duplicate.”

---

## 5. Share link + guest suggestion (45s)

1. Open **Share**, create the view-only link.
2. Open it in the guest window.
3. Leave a suggestion: “Add a mosque stop before the airport.”
4. Back as owner, open **Share** and show the suggestion inbox.
5. Resolve it.

Line:

> “Guests do not need an account, and the owner still controls the plan.”

---

## 6. Money (45s)

1. Open **Expenses**.
2. Show travellers, payer/split, settle-up (“Omar pays Aisyah”).
3. Show the budget card and category allocation.
4. Point out multi-currency and the offline snapshot.

Line:

> “The trip budget is not a spreadsheet someone forgets to update.”

---

## 7. Trip memories (30s)

1. Open **Photos**.
2. Click a photo to open the viewer; edit a caption.
3. As owner/editor, point out **Choose photo** and delete.
4. Sign in as the viewer: photos are visible, but there is no upload or delete.
5. Mention files live in Neon Object Storage and deletion removes the object.

Line:

> “The memories stay with the plan, and the same role rules apply.”

---

## 8. Admin and operations (40s)

1. Open **Admin**.
2. Show users/trips/locations with pagination.
3. Show integration status and live nearby places.
4. Cut to the health endpoints:
   - `/health/ready` → database up, version
   - `/api/health` → web up

Line:

> “The boring parts are wired: health checks, request IDs, rate limits, backups
> and a migration path.”

---

## 9. Mobile pass (30s)

Repeat the trip overview and Planner at 390px width. Show:

- bottom navigation
- full-width actions
- offline banner above the nav
- no horizontal overflow

---

## 10. Close (20s)

> “Musafir-Go is a production-shaped PWA: role-based sharing, offline edits,
  optimistic locking, a job queue and a deploy runbook. The next step is beta
  usage, not more UI.”

Show the live URL and the case study link.

---

## Reset after the demo

- Delete the demo guest suggestion
- Revoke the share link
- Remove the demo activity and expense if they were created on a real trip
- Sign out of both browser profiles

---

## Short version (60 seconds)

1. Open the Osaka trip → Planner
2. Toggle offline → add one activity
3. Toggle online → show it sync
4. Open Members → show owner/editor/viewer
5. Open Share → show the guest suggestion inbox
6. Open Admin → show the operations view
