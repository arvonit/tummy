# Architecture

## Repo layout (monorepo)

```
tummy/
├── app/                  iOS app (Xcode project, single target + unit tests)
│   ├── Tummy.xcodeproj
│   ├── Tummy/
│   └── TummyTests/
├── docs/                 Design docs and build plans
├── supabase/             Migrations, seed data, edge functions (later)
└── services/             Our own backend services (later; e.g., the API)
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
- **Photos**: Cloudflare R2, not Supabase Storage, because R2 has no egress fees and the Feed is
  mostly photos. Postgres keeps only each photo's R2 key.
  - The app downscales each photo on device (about 1080 px, JPEG quality 0.7) and also makes a
    ~300 px thumbnail. The Feed and Place screen show thumbnails, and the full photo loads only
    when tapped.
  - Uploads and reads go through short-lived presigned URLs from a Supabase Edge Function. It
    checks the user's Supabase JWT and, for reads, the same visibility rule as RLS, so private
    and blocked accounts' photos stay hidden. The bucket itself is private.
  - Keys look like `rankings/<ranking_id>/<photo_id>.jpg` (plus `-thumb.jpg`) and
    `avatars/<user_id>.jpg`, so removing a ranking or deleting an account can delete by prefix.
  - The app caches images on device so scrolling doesn't download them again.
- Multi-step logic (inserting a ranking and shifting positions) runs in SQL functions called over
  RPC, so the invariants live on the server.

**Phase 2, own the API:** a service in `services/api` sits in front of Postgres. The app switches
store implementations. Supabase can stay as the hosted Postgres and Auth provider, and photos stay
on R2.

## Data model (draft)

```
profiles      id (= auth uid), username unique, display_name, avatar_r2_key null, is_private,
              activity_seen_at, created_at
blocks        blocker_id, blocked_id, created_at
              PK (blocker_id, blocked_id)
reports       id uuid, reporter_id, ranking_id null, reported_user_id null,
              reason ('spam' | 'inappropriate_photos' | 'harassment' | 'other'), created_at
follows       follower_id, followee_id, status ('pending' | 'accepted'), created_at,
              accepted_at null (set only when a request is approved)
              PK (follower_id, followee_id)
restaurants   id uuid, apple_place_id unique null, name, address, latitude, longitude,
              cuisine, neighborhood, created_at
rankings      id uuid, user_id, restaurant_id,
              category ('restaurant' | 'bar' | 'bakery' | 'cafe' | 'dessert'),
              bucket ('like' | 'fine' | 'dislike'), position int, notes text, dishes text[],
              ranked_at, updated_at, imported_at null
              UNIQUE (user_id, restaurant_id), UNIQUE (user_id, category, bucket, position)
ranking_photos id uuid, ranking_id, r2_key, thumb_r2_key, sort_order, width, height
bookmarks     id uuid, user_id, restaurant_id, category, created_at
              UNIQUE (user_id, restaurant_id)
```

Feed items are rankings (by `updated_at`) and bookmarks from accounts the viewer follows, which
RLS filters through `follows`, `is_private`, and `blocks`.
