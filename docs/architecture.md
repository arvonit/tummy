# Architecture

## Repo layout (monorepo)

```
tummy/
├── app/                  iOS app (Xcode project, single target + unit tests)
│   ├── Tummy.xcodeproj
│   ├── Tummy/
│   └── TummyTests/
├── docs/                 Design docs and build plans
├── supabase/             Migrations, seed data, Edge Functions, pgTAP tests, and scripts
├── scripts/              check.sh runs every backend check, and deploy.sh deploys
└── services/             Our own backend services (phase 2; e.g., the API)
```

There's only one client, so it lives in `app/` rather than `apps/ios/`. The models and score
engine stay in the app target for now. Move them into a Swift package only if test speed or reuse
calls for it.

## iOS client

### Platform and language

- iOS 27.2 deployment target, Xcode 27.
- Swift 6 language mode, default actor isolation `MainActor`, approachable concurrency.
- Pure logic (the score engine and models) is `nonisolated` with `Sendable` value types so it can
  be tested and used off the main actor.

### UI approach

Code style follows `~/Development/Archive/Schreiber`:

- **Programmatic UIKit shell** with no storyboards. `SceneDelegate` builds the root
  `UITabBarController`, which holds one `UINavigationController` per tab.
- **View controllers** follow a `configViewController()`, `configCollectionView()`,
  `configDataSource()` sequence called from `viewDidLoad()`.
- **Lists** are always `UICollectionView` with a compositional list layout and a
  `UICollectionViewDiffableDataSource`. Never use SwiftUI `List` for long or intensive lists.
- **Cell content** is SwiftUI, rendered with `UIHostingConfiguration` inside
  `UICollectionView.CellRegistration`. Registration factories live in a `ViewHelper` enum.
- **Simple or static screens** (settings, forms, small sheets) can be pure SwiftUI hosted in a
  `UIHostingController`.
- **Previews**: every view gets a `#Preview`. Since Xcode 15 the macro takes a UIKit `UIView` or
  `UIViewController` directly, so no wrapper types are needed.

### Data access

Screens never talk to a backend directly. Each domain gets a store protocol. Stores are
`Observable` classes that expose their loaded data as properties and change it through async
methods:

```swift
protocol RankingStore: AnyObject, Observable {
    var rankings: [Ranking] { get }   // every user's
    func rank(_:category:bucket:at:by:details:) async throws -> Ranking
    func updateDetails(_ id: Ranking.ID, _ details: RankingDetails) async throws
    func importRankings(_ imported: [Ranking]) async throws
    func delete(_ id: Ranking.ID) async throws
}
```

UIKit screens read stores in `updateProperties()` and SwiftUI views read them in `body`, so both
redraw when the data changes. The other stores:

- `UserStore`: users, follows (pending or accepted), blocks, and when you last opened the inbox.
  It follows, unfollows, answers requests, removes followers, blocks and unblocks, and updates
  your profile, including its photo.
- `ModerationStore`: reports of rankings and profiles. The sample one keeps them in memory; a
  `reports` table replaces it.
- `BookmarkStore`: everyone's Want to Try bookmarks.
- `AuthStore`: sign out and delete account. The sample version rebuilds the app on fresh sample
  data; Supabase Auth replaces it.
- `RecentSearchStore`: recent place searches, recent people, and hidden suggestions. It stays on
  the device (`UserDefaultsRecentSearchStore`, keyed by user) and is never synced. Signing out
  clears it.

The tab bar uses the `UITab` API. The + is a `UISearchTab` only so it sits apart at the trailing
end: `TabBarController` turns down its selection and presents one long-lived `AddViewController`
(in its own navigation controller) with UIKit's zoom transition out of the + button. A drag down
dismisses it only from the top strip or People's list at its top, so the map still pans. The
`UISearchController` sits in the bottom toolbar (iOS 26 toolbar search integration).
`AddSearchModel` holds the Add view's shared state. Its Places map is a UIKit `MKMapView` with reusable
`PlacePinAnnotationView`s that cluster into count bubbles; the old SwiftUI `SearchMapView` stays
in the project for comparison, reachable from a debug-only Settings row.

`SceneDelegate` creates one `AppContext` (the stores plus a location manager) and
`TabBarController` passes it to every tab, so a change in one tab shows in the others.
`AppContext.canSee(_:)` is the one privacy rule every screen uses: you, public accounts, and
private accounts that accepted your follow, unless either of you blocked the other. Search,
suggestions, and follower lists drop blocked people through `AppContext.unblocked(_:)`, and
rankings you reported stay out of your Feed and Place screens.

Feed and inbox items aren't stored. `FeedItem` builds one item per ranking from rankings and
bookmarks, dated by `updatedAt` and reading "re-ranked" once it's later than `rankedAt`. A Beli
import collapses into one "imported N places" item per person. `ActivityItem` builds the inbox
from follows, first rankings, and bookmarks.

The Beli import lives in `Import/`: `BeliCSV` parses the file, and `BeliImportModel` matches
each row to an Apple place (geocoding the address, then searching nearby), holds the review, and
turns accepted rows into rankings ordered by Beli score.

- **Now**: the `Sample*` stores keep data in memory, loaded from bundled JSON.
- **Soon**: `SupabaseRankingStore` built on `supabase-swift`.
- **Later**: an implementation that calls our own API in `services/api`, with no screen changes.

Places on the map come from Apple Maps through `PlaceStore`, whose only implementation is
`MapKitPlaceStore`. A `Place` is keyed by Apple's map item ID, and `Restaurant.mapItemID` links a
ranking to it. That's the same key as `restaurants.apple_place_id` below. Until the backend has
real averages, `SampleData.communityScore(for:)` makes up each place's community score.

Offline storage and caching are deferred. When they're added, GRDB (SQLite) is the leading
candidate because its tables mirror the Postgres schema.

## Backend

**Phase 1, sharing with friends: Supabase direct.**

- **Auth**: Supabase Auth with Sign in with Apple.
- **Database**: Postgres, with Row Level Security enforcing private-account visibility.
- **Photos**: Supabase Storage, in two private buckets, for now (decision 40). Postgres keeps only
  each photo's ID, and the file path comes from it.
  - The app downscales each photo on device (about 1080 px, JPEG quality 0.7) and also makes a
    ~300 px thumbnail. The Feed and Place screen show thumbnails, and the full photo loads only
    when tapped.
  - The app uploads with the Storage SDK and reads through signed URLs that last an hour, signed
    in batches. Storage policies reuse the ranking and profile visibility rules, so private and
    blocked accounts' photos stay hidden.
  - Paths look like `<ranking_id>/<photo_id>.jpg` (plus `-thumb.jpg`) in `ranking-photos`, and
    `<user_id>.jpg` in `avatars`, so removing a ranking or deleting an account can delete by
    folder.
  - Uploads stop at 800 MB in total and at 30 photos per person per day, before the Free plan's
    1 GB, which would restrict the whole project. Files are JPEGs up to 1 MB.
  - The app caches images on device so scrolling doesn't download them again.
  - If the app grows to hundreds of users, photos move to Cloudflare R2, which has no egress
    fees. The paths and the purge queue's `bucket/path` keys are kept so that move stays small.
- **Writes**: every mutation is an RPC (a SQL function called through PostgREST) that acts as
  `auth.uid()`. Clients have no insert, update, or delete grants on any table. `rank` takes a
  per-user advisory lock, validates the position, and shifts the list, so concurrent calls can't
  break the dense positions.
- **Reads**: tables are readable under RLS, and every policy goes through one
  `can_see(viewer, owner)` that mirrors `AppContext.canSee`. Deleted and blocked accounts are
  invisible. `feed_page`, `inbox_page`, and `place_scores` return pages with live scores.
- **Scores**: `score_curve` is an `IMMUTABLE` SQL port of `ScoreCurve`, checked against the same
  vectors as the Swift tests. Scores are never stored.
- **The Feed** is a SQL query at read time. It unions rankings, bookmarks, and one import summary
  per person, for you and the people you follow, and pages by keyset on `(sort_at, id)`. Nothing is
  fanned out, which is fine at friends scale. Stored timelines can come later behind the same RPC.
- **The activity inbox** is rows in `inbox_items`, written by triggers in the same transaction as
  the ranking, bookmark, or follow. Pending requests are read live. Pushes will hang off these rows.
- **Photo cleanup**: deleting a ranking, photo, or account queues a job in `private.purge_jobs`.
  Every 5 minutes `pg_cron` calls the `purge` Edge Function through pg_net, with its URL and secret
  in Vault. It deletes the files through the Storage API, then for an account the auth user, which
  cascades every row.
  Failures retry with backoff. A deleted account is hidden as soon as `delete_account` returns.
- **Edge Functions**: only `purge`, which works the queue. A daily cron job also queues photo
  files that were uploaded but never attached.
- **Deploys**: there's no CI/CD. `scripts/check.sh` runs every check locally, and
  `scripts/deploy.sh` deploys to the Supabase project from your Mac when you choose, asking first.
- **Locally**: `supabase start` runs the stack, including Storage, in Docker.
  `supabase/README.md` has the commands.

**Phase 2, own the API:** a service in `services/api` sits in front of Postgres. The app switches
store implementations. Supabase can stay as the hosted Postgres and Auth provider, and photos move
to R2.

## Data model

As built in `supabase/migrations/`:

```
profiles        id (= auth uid), name, handle (unique ignoring case), is_private,
                avatar_updated_at null, activity_seen_at, created_at, deleted_at null
follows         follower_id, followee_id, status ('pending' | 'accepted'), created_at,
                accepted_at null (set only when a request is approved)
                PK (follower_id, followee_id)
blocks          blocker_id, blocked_id, created_at
                PK (blocker_id, blocked_id)
restaurants     id uuid, apple_place_id unique, name, cuisine null, neighborhood, latitude,
                longitude, created_at
rankings        id uuid, user_id, restaurant_id, category, bucket, position int, notes, dishes[],
                ranked_at, updated_at, imported_at null
                UNIQUE (user_id, restaurant_id)
                UNIQUE (user_id, category, bucket, position), checked at commit
ranking_photos  id uuid, ranking_id, sort_order, width, height, created_at
bookmarks       id uuid, user_id, restaurant_id, category, created_at
                UNIQUE (user_id, restaurant_id)
reports         id uuid, reporter_id, ranking_id null, reported_user_id null, reason, created_at
                exactly one target
inbox_items     id uuid, recipient_id, actor_id, kind, ranking_id null, bookmark_id null,
                created_at; rows cascade with their ranking or bookmark
device_tokens   token, user_id, created_at, updated_at
private.purge_jobs  id, kind, keys[], prefixes[], user_id null, attempts, run_after,
                leased_until, last_error
```

Storage paths are derived rather than stored: `<ranking_id>/<photo_id>.jpg` (plus `-thumb.jpg`)
in the `ranking-photos` bucket, and `<user_id>.jpg` in `avatars`.
