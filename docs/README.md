# Tummy docs

Tummy is an iOS social app for ranking restaurants with friends. It is modeled on Beli, with one
key difference: scores within each bucket follow a bell curve instead of being spread evenly, so
most places land around 7.5–8.5 and a 10 is genuinely rare.

| Doc | What's in it |
| --- | --- |
| [product.md](product.md) | Features, navigation, social model, and what's out of scope |
| [rating-system.md](rating-system.md) | Buckets, the comparison flow, and the bell-curve score math |
| [architecture.md](architecture.md) | Repo layout, iOS client architecture, backend, and data model |
| [decisions.md](decisions.md) | Major architectural and app-wide decisions and the reasoning behind each |
| [plans/](plans/) | Step-by-step build plans, one per UI piece, each with a decision matrix for that feature |

## Build order

The app is built one UI component at a time against static sample data, so each piece can be
debugged in isolation before any backend exists.

1. **My Lists + score engine** — [plans/01-my-list.md](plans/01-my-list.md)
2. **Search tab (full-screen map) + a minimal Restaurant detail screen** —
   [plans/02-search-map.md](plans/02-search-map.md). Built before the rate flow, so the map can
   start it.
3. **Rate flow (details sheet → comparisons → result), Feed, and Profile** —
   [plans/03-feed-profile-rating.md](plans/03-feed-profile-rating.md). One plan covering what used
   to be steps 3, 4, 6, and 7, since the Feed and Profile show what the rate flow creates.
4. **Social graph, search sheet, Place screen, bookmarks, and settings** —
   [plans/04-social-search-settings.md](plans/04-social-search-settings.md). Follows and private
   accounts, the activity inbox, live search for places and people, the rest of the Place screen
   (all scores, visit history, and friends), Want to Try bookmarks, editing and deleting visits,
   and Settings. Still on sample data.
5. **Add tab** — [plans/05-add-tab.md](plans/05-add-tab.md). The Search tab becomes a + set
   apart in the tab bar, with a Places / People switch, the iOS 26 system search field, a UIKit
   map with clustered pins, recents, and suggestions.
6. **MVP polish** — [plans/06-mvp-polish.md](plans/06-mvp-polish.md). One ranking per place
   (visits are gone; re-rank to change it), report and block, profile photos, the Beli CSV
   import, and App Store assets (placeholder icon, launch screen, and privacy manifest).
7. Supabase backend (auth, Postgres, and push notifications) with photos on Cloudflare R2
   replaces the sample repositories

Steps 1–7 make the MVP, which ships to friends through TestFlight.
