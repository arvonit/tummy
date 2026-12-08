# App-wide decisions

Major architectural and app-wide decisions. Decisions that only affect one feature live in that
feature's plan in [plans/](plans/), in its **Decision matrix** section. Add new entries at the
bottom, and mark any that are later reversed instead of deleting them.

| # | Decision | Why |
| --- | --- | --- |
| 1 | Ranked order is the source of truth, and scores come from rank through a truncated-normal curve per bucket | Gives more 7.5–8.5s than 10s, which is the app's core difference from Beli |
| 2 | Buckets: like 6.5–10, fine 4–6.5, dislike 0–4, σ = range / 4 | People mostly log places they liked. Constants are kept in one place for tuning |
| 3 | Five categories (Restaurants, Bars, Bakeries, Cafes, Dessert), each its own ranked list with its own buckets and curve | Matches Beli. Cross-category comparisons are meaningless. Shorter names than Beli's "Coffee & Tea" and "Ice Cream & Dessert" |
| 4 | Rank places only; dishes are tags on visits. **Updated by plan 06:** dishes are tags on the ranking (decision 28) | Keeps the data model and comparisons small for v1 |
| 5 | One ranking per user per place; revisits add visits and can re-rank. **Reversed by plan 06:** there are no visits (decision 28) | No duplicates in the list, and history is kept |
| 6 | Visit fields: date, notes, dish tags, and up to 5 photos. **Reversed by plan 06:** notes, dishes, and photos live on the ranking, and there's no visit date (decision 28) | Rich enough to be social without being heavy |
| 7 | Comparison uses binary insertion with forced choice and no tie button. **Updated by plan 03:** a Skip button stops and inserts at the current comparison | Matches Beli's behavior. Skip is a way out when two places feel equal |
| 8 | Apple MapKit for place search and data | Free, no API key, native. Our own UUIDs plus Apple's place ID for de-duplication |
| 9 | Public by default, with an optional private account that requires approved follows | Beli-like discovery while still allowing privacy |
| 10 | Four tabs (Feed, My Lists, Search, Profile) plus a modal rate flow. **Updated by plan 04:** the Feed tab is now Home, and tabs show icons only. **Updated by plan 05:** Search is replaced by a + Add tab (decision 27) | Rating is an action, not a destination |
| 11 | Search tab is a full-screen map with a bottom-pinned search bar and a results sheet. **Replaced by plan 05:** the Add tab uses the system search field and a panel above it | Lets people explore by map and rate straight from a pin |
| 12 | Backend v1 is Supabase direct with RLS; the long term is our own API in `services/`. **Confirmed by plan 07** (decision 31) | Quickest way to share with friends. Store protocols make the switch cheap |
| 13 | No Realm | MongoDB deprecated Atlas Device Sync in 2024, and the SDK is only community-maintained |
| 14 | Offline caching is deferred (GRDB is the leading candidate) | Not needed to debug the UI or share with friends |
| 15 | Monorepo: `app/`, `docs/`, `supabase/`, `services/` | Only one client is planned, so no `apps/ios` nesting |
| 16 | Single app target plus a test target, Swift 6 mode, default MainActor isolation | Simple. Extract a package only if needed |
| 17 | Unit tests live in `app/TummyTests` (Swift Testing), run through a shared `Tummy` scheme | Xcode's `<Target>Tests` convention. Auto-generated schemes have no test action |
| 18 | UIKit shell, collection-view lists, SwiftUI cells and simple controls or screens (Schreiber style) | SwiftUI for speed of building; UIKit where list performance matters |
| 19 | Screens get data from `*Store` protocols (e.g., `RankingStore`) with sample implementations first | Swap sample data, Supabase, and our own API without touching UI code |
| 20 | Build one UI piece at a time against static sample data, each with its own plan | Each part is debuggable in isolation |
| 21 | The category type is `PlaceCategory`, not `Category` | Foundation exposes an Objective-C `Category` type, which makes the name ambiguous |
| 22 | Stores are `Observable` classes exposing loaded data as properties. UIKit screens read them in `updateProperties()`, SwiftUI views in `body` | Every tab updates after a change with no notification glue. A backend store keeps a cache of the same shape |
| 23 | iPhone only (`TARGETED_DEVICE_FAMILY` = 1), no iPad layout | On Apple silicon Macs the app runs as "Designed for iPhone" in a phone-sized window instead of stretching to an iPad layout. An iPad layout can come later |
| 24 | Import Beli rankings only from a user-supplied file (plan 06: a CSV, on an empty account only). Tummy never takes Beli credentials or calls Beli's private API | Beli has no public API or export, and its terms ban scraping and reverse engineering. Calling it could cost users their Beli accounts, risk App Store review, and break without warning. A US data request isn't guaranteed (its privacy policy promises a copy only in the EEA and UK) |
| 25 | Want to Try bookmarks are in v1, with the same privacy as rankings, and they post to the Feed | People asked for them, and they feed the activity inbox. Reverses product.md's earlier out-of-scope line |
| 26 | Privacy is one visibility rule: `AppContext.canSee(_:)` now, row-level security later | Every screen hides private accounts the same way, and the rule maps one-to-one onto RLS |
| 27 | The tab bar is Home, My Lists, and Profile, plus a + Add tab built as an iOS 26 search-role `UITab`, so it sits apart and becomes the system search field. **Updated by plan 06:** the + presents a full-screen Add view with a zoom transition and a bottom search field instead of becoming the tab bar's field | One native search field for places and people, and the + stands out like Beli's |
| 28 | One ranking per place with no visits. A ranking holds its notes, dishes, and photos, plus `rankedAt` and `updatedAt`. Going again means re-ranking, which always compares and moves it up the Feed | Simpler model and UI. Visit history added little over a re-rank |
| 29 | Blocking is part of `canSee`: either person blocking the other hides both ways, and block removes follows in both directions | Apple requires blocking for user content, and one rule keeps every screen consistent and maps onto RLS |
| 30 | **Reversed for now by decision 40:** photos are in Supabase Storage until the app outgrows it. **Updated by plan 07:** the `photo-urls` Edge Function reads `ranking_photos` with the caller's JWT, so RLS applies the visibility rule (plan 07, decision 11). Photos live in Cloudflare R2, not Supabase Storage. The bucket is private, and a Supabase Edge Function hands out short-lived presigned URLs after checking the JWT and the visibility rule. The app uploads a downscaled photo plus a thumbnail and caches both | R2 has no egress fees, and the photo-heavy Feed would use up Supabase's free bandwidth first. Presigned URLs keep private and blocked accounts' photos as hidden as their rankings |
| 31 | The backend is Supabase only: Auth, Postgres with RLS, SQL RPCs, and two Edge Functions. No GCP and no Rust service for the MVP | The easiest path to friends on TestFlight. `services/` stays for phase 2 |
| 32 | The Feed is a SQL query at read time, not stored timelines | It can't drift from the source tables, and it's milliseconds at friends scale. Timelines can come later behind the same RPC |
| 33 | The activity inbox is rows written by triggers in the same transaction. Place activity counts only people you follow | Cheap reads and unread checks, and pushes can hang off the rows |
| 34 | Scores are computed in SQL by a port of `ScoreCurve`, checked against shared test vectors, and never stored | Pages and averages need server-side scores, and stored scores would go stale on every insert |
| 35 | Every write is an RPC acting as `auth.uid()`. Clients have no table write grants | Invariants like dense positions live on the server, safe under concurrency |
| 36 | Photo deletions go through a purge queue that `pg_cron` works every 5 minutes, with retries. Account deletion hides the account at once and deletes the auth user last | One retrying path for every R2 deletion, and no orphaned photos |
| 37 | No backups for the MVP. `supabase/README.md` documents a manual `supabase db dump` | Accepted risk at friends scale |
| 38 | **Reversed for now by decision 40.** Terraform in `infra/` manages R2: the bucket, CORS, and a token scoped to the bucket | Reproducible, and rotating the token is one apply |
| 39 | No CI/CD. `scripts/check.sh` runs every backend check locally, and `scripts/deploy.sh` deploys from your Mac after a confirmation | Running the full Supabase stack on every push would use up the GitHub Actions minutes. Deploys happen when you choose |
| 40 | Photos live in Supabase Storage for now: two private buckets of JPEGs up to 1 MB, uploaded and signed by the app, with policies that reuse the visibility rules. Uploads stop at 800 MB in total and 30 photos per person per day. Cloudflare R2 comes back if the app grows to hundreds of users, and `infra/` keeps its Terraform locally, out of git | The Free plan can't bill, while R2 needs a card and has no spending cap. Stopping below Supabase's 1 GB keeps the whole project from being restricted |
