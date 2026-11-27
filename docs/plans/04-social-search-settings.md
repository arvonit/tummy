# Plan 04: Social graph, search sheet, Place screen, bookmarks, and settings

> **Status: built** on branch `feature/social-search-settings`, branched from `main`. Decisions
> made along the way are in the decision matrix below.

## Context

Plans 01–03 built My Lists, the Search map, the rate flow, Feed, and Profile against in-memory
sample data. Tummy can't do anything social yet:
- You can't follow anyone.
- Search only drops pins.
- The Place screen shows only your own score.
- There's no way to save places to try.
- You can't edit or delete a visit, and there's no Settings screen.

This plan covers MVP pieces 2, 3, and 5, plus bookmarks, all still on sample stores so the
Supabase plan only swaps implementations. Pieces 2, 3, and 5 come from the list of missing MVP
work: the social graph, editing and settings, and search with the Place screen.

The first implementation step copies this plan to `docs/plans/04-social-search-settings.md`,
which keeps the decision matrix (CLAUDE.md convention). Work happens on a new branch,
`feature/social-search-settings`, cut from `main` (plan 03's branch is already merged).

**Done when:**
- You can follow, unfollow, and request to follow people from search, Profiles, and follower
  lists. Private accounts lock until a request is approved in the activity inbox.
- Typing in search shows your and friends' places, people, and Apple suggestions live.
- The Place screen shows your score, friend score, and community score, your visits, friends who
  went, and friends who bookmarked it.
- Bookmarks work everywhere, with a Want to Try list in My Lists and their own pin style.
- You can edit and delete visits and remove rankings, with confirmations.
- Settings has Edit Profile, About, Sign Out, and Delete Account. Sign Out and Delete Account
  reset the sample data.
- All tests pass, and every flow is checked in the simulator.

## Decision matrix

| # | Decision | Options considered | Chosen | Why | From |
| --- | --- | --- | --- | --- | --- |
| 1 | Scope | One plan; two plans | One plan covering social, search, the Place screen, and (added later) bookmarks and settings | The results sheet holds both places and people | Grill-me |
| 2 | When results show | Live as you type; on submit; live places only | Live as you type with `MKLocalSearchCompleter`. Submitting drops every result as a pin | Apple Maps behavior | Grill-me |
| 3 | Sheet shape | Bar opens a sheet; always-on sheet | The floating bar opens a large sheet with a focused field. After submitting, a List button on the bar reopens the results at medium size | Works with the tab bar | Grill-me |
| 4 | Place rows | Yours first; Apple only; ranked only | Places you or people you follow ranked come first (with a score badge), then Apple's places and search suggestions | Your own places come up instantly | Grill-me |
| 5 | People rows | Mixed sections; toggle; `@` prefix | A People section between yours and Apple's, capped at 3 plus Show All, each with a Follow button | Easy to find without a mode switch | Grill-me |
| 6 | Private accounts | Build now; later | Now: `User.isPrivate` and `Follow.status` (pending or accepted). A locked profile shows the header, counts, and Follow | Designs the UI states before RLS | Grill-me |
| 7 | Requests UI | Profile rows; activity inbox | A bell on the Feed opens an activity inbox, like Beli | User's call | Grill-me |
| 8 | Inbox items | Requests, follows, and overlap; requests and follows only | Requests pinned at the top. Then: started following you, accepted your request, ranked a place you ranked, ranked a place you bookmarked, bookmarked a place you ranked. An unread dot shows on the bell | All derived, so nothing new is stored | Grill-me |
| 9 | Settings and Private switch | Gear to Settings; Edit Profile | Both. The gear opens Settings, and the Edit Profile sheet holds name, @handle, and Private | User's call | Grill-me |
| 10 | Settings contents | Stub; none | Account: Edit Profile. About: version. Sign Out and Delete Account come from decision 19 | Leaves room for piece 3's rows | Grill-me |
| 11 | Bookmarks | Out of scope; now | Now. This reverses product.md's v1 out-of-scope line | User's call | Grill-me |
| 12 | Where to bookmark | Everywhere plus My Lists; Place screen plus Profile | The map card, Place screen, Feed cells, and result rows. My Lists gets a Been / Want to Try switch. Bookmarks get their own pin style. Ranking a place removes your bookmark of it | Like Beli | Grill-me |
| 13 | Bookmark visibility | Visible with inbox; plus Feed; private | Same privacy as rankings, a Want to Try row on Profile, and "X bookmarked Y" Feed items | User's call | Grill-me |
| 14 | Place screen | Scores, visits, and friends; your visits only | A row with your score, friend score (average and count), and community score. Then Your Visits, Friends Who Went, and friends who bookmarked it | Makes the Place screen social | Grill-me |
| 15 | Follow button and lists | Tappable counts, with or without removing followers | Counts push people lists. The button reads Follow, Follow Back, Requested (tap to cancel), or Following (confirm to unfollow). Swipe to remove one of your followers | Full control without blocking | Grill-me |
| 16 | Editing visits | … menu everywhere; Place screen only | A … menu with Edit and Delete on your Feed and Profile cells and on Place screen visit rows. Edit reuses the details sheet for notes, dishes, photos, and date only | Fix things where you see them | Grill-me |
| 17 | Deleting the last visit | Offer to remove the place; allow zero visits | The confirmation offers "Remove from My Lists", which deletes the ranking | A ranking always has a visit | Grill-me |
| 18 | Removing a ranking | Confirm in two places; instant swipe | Add a confirmation to the My Lists swipe, plus a "Remove from My Lists" menu on the Place screen | Can't be undone | Grill-me |
| 19 | Sign Out and Delete Account | Build the UI with stub actions; wait for the backend | Real confirmations (Delete Account asks you to type your @handle). An `AuthStore` protocol; the sample one rebuilds the app with fresh sample data | Testable now, and Supabase swaps in later | Grill-me |
| 20 | Privacy rules | Each screen filters; one shared check | `AppContext.canSee(_:)` is the one check used by the Feed, Profile, Place screen, search, and inbox | One place to mirror in RLS | Planning |
| 21 | Switching between private and public | — | Going private keeps your followers. Going public approves any pending requests | Matches Instagram | Planning |
| 22 | Bookmark storage | Add to `RankingStore`; a new store | A new `BookmarkStore` in `AppContext` | Mirrors a `bookmarks` table | Planning |
| 23 | Feed and activity items | Stored; derived | Derived. `FeedItem` gains a bookmark kind, and the new `ActivityItem` is built from follows, rankings, and bookmarks | Matches plan 03's decision 13 | Planning |
| 24 | Lists screen | A new bookmarks screen; generalize My Lists | `MyListsViewController` becomes `ListsViewController(user:)`, with Been / Want to Try. A friend's Want to Try row opens it read-only | One screen for every list | Planning |
| 25 | Unread tracking | — | `UserStore.activitySeenAt`, updated when the inbox appears | Becomes `profiles.activity_seen_at` later | Planning |
| 26 | Sample bookmarks | New places with made-up Apple IDs; existing places | Move your Morgenstern's and Veniero's rankings to bookmarks. Friends already ranked them, so the inbox shows "ranked a place you bookmarked" | Every sample place keeps a real `mapItemID` | Build |
| 27 | Overlap items | Any shared place; only when they ranked after you | Only after your own ranking or bookmark | Otherwise the inbox fills with years-old overlaps | Build |
| 28 | Lists header | Chips with a callback; an observable filter | `ListsFilter` (`@Observable`) holds the mode and category. The header binds to it and the screen reads it in `updateProperties()` | Your Profile's Want to Try row can switch the My Lists tab's mode | Build |
| 29 | Suggested search vs. place | Inspect the completion; resolve it | Resolve every suggestion with `MKLocalSearch`. One food place selects it; anything else runs as a search | `MKLocalSearchCompletion` doesn't say which kind it is | Build |
| 30 | Home tab | Keep Feed; rename | The Feed tab becomes Home with a house icon. "Tummy" in a bold serif replaces the bar title, and tabs show icons only, keeping their names as VoiceOver labels | User's call | Review |
| 31 | Your own Feed items | Your name; "You" | "You ranked…", like Beli | Reads naturally | Review |
| 32 | Location turned off | Nothing; an alert; a map button | The map stays on lower Manhattan, and a "Location Off" button replaces the location control and opens Settings. Turning it on later centers on you once | Apps can't ask again after a no | Review |
| 33 | Large text on counts and scores | Wrap; shrink | Labels stay on one line and shrink, and the count row is top-aligned | "Followers" broke mid-word at accessibility sizes | Build |
| 34 | Unread dots in the inbox | Indent every row; indent only unread rows; no indent once all are read | While anything is unread, every row keeps a 16-point space for the dot so avatars line up. When nothing is unread, no row is indented | Avatars stay aligned, and a fully read list sits flush | Review |
| 35 | Selecting a searched place | Set the selection right away; on the next run-loop turn | Select it on the next run-loop turn, after its pin is drawn | The map drops a selection whose pin isn't drawn yet, so the card didn't show | Build |

## How the code should be written

- Follow plan 03's section of the same name. In short:
  - Schreiber style with `configViewController()`, `configCollectionView()`, and
    `configDataSource()`.
  - Long lists are collection views with `UIHostingConfiguration` cells. Simple screens are
    SwiftUI.
  - Xcode headers dated 11/26/26, and the blank-line rule.
  - No new dependencies.
- Explain post-2022 concepts in the final summary. The new ones in this plan are
  `MKLocalSearchCompleter` with an `@Observable` wrapper, `UIBarButtonItem.badge`, SwiftUI
  `.searchFocused`/`@FocusState` in sheets, and `presentationDetents` with selection.
- Check the UI in the simulator and keep it running. Don't commit until the user says to.

## Steps

### 1. Models — `app/Tummy/Models/`
- `User`: make `name` and `handle` `var`, and add `var isPrivate = false`. Add
  `static func isValidHandle(_:)`, which allows 3–20 letters, numbers, `_`, or `.`.
- `Follow`: add `status: FollowStatus` (`.pending` or `.accepted`), `createdAt`, and
  `acceptedAt: Date?`.
- `Bookmark.swift` (new): `id`, `userID`, `restaurant: Restaurant`, `category`, and `createdAt`.
  The restaurant is a snapshot like `Ranking`'s. It's built from a `Place` with the existing
  `Restaurant(_ place:)`.
- `FeedItem`: change to `id`, `user`, `date`, and
  `kind: .visit(ScoredRanking, Visit, isFirst:) | .bookmark(Bookmark)`.
  `items(rankings:visits:bookmarks:users:showing:)` merges both, newest first.
- `ActivityItem.swift` (new): `id`, `user`, `date`, and
  `kind: .followRequest | .newFollower | .acceptedRequest | .rankedYourPlace(theirs, yours) |
  .rankedYourBookmark(ScoredRanking) | .bookmarkedYourPlace(Bookmark)`. It has a pure
  `static func items(for me:, follows:, rankings:, visits:, bookmarks:, users:, visible:)`.
  Requests come back separately from the rest. Only first visits count as "ranked".
- `PlaceSummary`: add `isBookmarked`.

### 2. Stores — `app/Tummy/Stores/`
- `UserStore`: replace `currentUser` storage with `currentUserID` plus a computed `currentUser`,
  so edits show everywhere. Add `activitySeenAt` and these async throwing methods:
  - `follow(_:)`, which creates a pending follow for a private account and an accepted one
    otherwise
  - `unfollow(_:)`, which also cancels a pending request
  - `approveRequest(from:)` and `declineRequest(from:)`
  - `removeFollower(_:)`
  - `updateProfile(name:handle:isPrivate:)`, which throws `.handleTaken` or `.invalidHandle`.
    Going public approves pending requests.
  - `markActivitySeen()`

  Extension helpers:
  - `followStatus(from:to:)`
  - `followers(of:)` and `following(of:)`, which now count accepted follows only
  - `pendingRequests(to:)`
- `BookmarkStore.swift` (new): `protocol BookmarkStore: AnyObject, Observable` with
  `bookmarks`, `add(_ place: Place, by:)`, and `remove(_ id:)`, plus `SampleBookmarkStore`.
- `RankingStore`: add `updateVisit(_:)` and `deleteVisit(_:)`. Deleting the last visit is
  blocked in the UI (decision 17), and the store asserts it doesn't happen.
- `AuthStore.swift` (new): `signOut()` and `deleteAccount()`. `SampleAuthStore` takes an
  `onReset` closure. `SceneDelegate` passes one that sets a fresh `TabBarController` as the
  window's root, so every sample store reloads.
- `AppContext`:
  - Add `bookmarkStore` and `authStore`.
  - `canSee(_ userID:)`: true for you, for public accounts, and when you have an accepted
    follow.
  - `followingIDs` (accepted), `feedItems`, `activityItems`, and `hasUnreadActivity`.
  - Place helpers for the Place screen: `friendRankings(for:)`, `friendScore(for:)` (average and
    count), `friendBookmarks(for:)`, and `myVisits(for:)`.
  - `myBookmark(for:)` and `toggleBookmark(_ place:)`.
  - `summary(for:)` sets `isBookmarked`.
- `RateFlowModel.save()`: after ranking, removes your bookmark of that place.

### 3. Sample data — `app/Tummy/SampleData/`
- `sample_users.json`:
  - Users gain `private`.
  - Follows become objects `{ follower, followee, status, daysAgo }`.
  - Add 3 users: Nora (private, not followed, so her profile is locked), and Theo and Ava, who
    each have a pending request to you.
  - Make one existing friend private but followed, to check the approved case.
- `sample_bookmarks.json` (new), `{ user, mapItemID, daysAgo }`, reusing places from
  `sample_rankings.json`:
  - Your bookmarks of places friends ranked.
  - Friends' bookmarks of places you ranked, so the inbox has those items.
- `SampleData`: decode both. `activitySeenAt` starts 2 days ago, so some items are unread.

### 4. Shared views — `app/Tummy/Views/`
- `FollowButton` (new): takes `user` and `context`, and shows the state from decision 15. It
  uses a `confirmationDialog` before unfollowing.
- `BookmarkButton` (new): toggles `context.toggleBookmark`. It's hidden once you've ranked the
  place.
- `PersonCellView` (new): avatar, name, @handle, and `FollowButton`.
- `PeopleViewController` (new, UIKit list): takes a title and a closure that returns users. It's
  used for Followers, Following, and Show All search results. On your own Followers list, swiping
  removes a follower.
- `PlacePinView`: bookmarked places get a bookmark badge in place of the checkmark.
  `SearchMapView.pins` adds your bookmarked places next to your ranked ones.
- `FeedCellView`: switch on `kind`.
  - Bookmark items read "**Maya** bookmarked **Place**", with category · area and the date.
  - Add `BookmarkButton`.
  - Your own visit items get a `Menu` with Edit and Delete.

### 5. Search sheet — `SearchMapView`, `SearchBarView`, new `Views/Search/`
- `SearchCompleter` (new, `@Observable`, an `NSObject` delegate wrapping
  `MKLocalSearchCompleter`):
  - `resultTypes = [.pointOfInterest, .query]` and `pointOfInterestFilter =
    PlaceCategory.mapFilter`.
  - Its region follows the map.
  - `results: [MKLocalSearchCompletion]`.
- `SearchSheetView` (new):
  - A focused `TextField`, then three sections:
    - **Your places:** `context` rankings by you and people you follow whose name matches.
    - **People:** name or handle matches, capped at 3, plus Show All.
    - **Apple:** completions.
  - Tapping a ranked place or Apple POI resolves a `Place` (Apple ones through
    `MKLocalSearch(request: MKLocalSearch.Request(completion:))`), closes the sheet, sets
    `searchResults = [place]`, and selects it.
  - A query suggestion or submit runs the full search, as `search()` does today.
  - A person closes the sheet and calls `onOpenUser`.
- `SearchBarView` becomes a tappable capsule that opens the sheet. Once results exist, it shows a
  List button that opens the sheet at `.medium`, and a clear button.
- `SearchMapView`:
  - Adds `@State isSearching` and `.sheet` with `presentationDetents([.medium, .large],
    selection:)`.
  - Adds `onOpenUser` and `onShowPeople` closures, which `SearchViewController` wires to
    `showProfile` and `PeopleViewController`.
  - `PlaceCardView` gains `BookmarkButton`.

### 6. Place screen — `Views/PlaceView.swift` (split into `Views/Place/`)
- Toolbar:
  - `BookmarkButton`.
  - When you've ranked the place, a … menu with "Remove from My Lists" (confirmation).
- `PlaceScoresView` (new): Your score, Friends (avg · n), and Community, as `ScoreBadgeView`s.
- **Your Visits**: date, notes, dishes, and photos, each with a … menu to edit or delete.
- **Friends Who Went**: avatar, name, score, and latest note. Tapping opens their Profile, through
  a new `onOpenUser` closure that `showPlace` wires to `showProfile`.
- **Want to Try**: an avatar row of friends who bookmarked it.
- All friend data goes through `canSee`.

### 7. Editing visits and rankings
- `RateFlowModel`: add an `init(editing visit:, context:)` mode. `RateDetailsView` hides the
  category, bucket, and re-rank controls, the title becomes "Edit Visit", and the button becomes
  Save, which calls `updateVisit`.
- `UIViewController+Navigation`: add `presentEditVisit(_:context:)` and
  `confirmDeleteVisit(_:context:)`.
  - Deleting your only visit shows "This is your only visit to X" with a destructive "Remove from
    My Lists" button.
  - Otherwise it shows "Delete Visit".
- Add `confirmRemoveRanking(_:context:)`: "Remove X? Its N visits and photos will be deleted."
  It's used by the Lists swipe and the Place menu.

### 8. Lists — rename `MyListsViewController` to `ListsViewController(user:context:)`
- Add a Been / Want to Try segmented `Picker` above the chips in the hosted header, and filter
  both modes by category.
- Want to Try rows use a new `BookmarkCellView` with name, category · area, community score, and
  "Saved Nov 8". Swiping removes the bookmark (yours only). Tapping opens the Place screen.
- Swipe actions only appear on your own lists. The tab passes the current user.

### 9. Profile and Settings — `ProfileViewController`, `Views/Profile/`, new `Views/Settings/`
- Header:
  - The Followers and Following counts become buttons that push `PeopleViewController`.
  - Someone else's profile shows a `FollowButton`.
  - Your own profile shows Edit Profile, and its navigation bar gets a gear.
- Rows: Been, then Want to Try (count). Your own open the Lists tab in that mode. A friend's push
  `ListsViewController(user:)`.
- Locked (`!canSee`): the header, a lock icon, and "This account is private. Follow to see their
  places." No lists, stats, or activity, and the counts can't be tapped.
- `SettingsView` (SwiftUI `Form`, pushed):
  - Account: Edit Profile.
  - About: the version from the bundle.
  - Sign Out, with a confirmation.
  - Delete Account, which opens a sheet where you type your @handle to enable the red button.
- `EditProfileView` (sheet `Form`): name, @handle (with inline validation and the
  taken-handle error), and Private Account, which shows a footer explaining requests. Cancel and
  Save.

### 10. Activity inbox — `ActivityViewController` (new), `Views/ActivityCellView.swift` (new)
- The Feed gets a bell `UIBarButtonItem`. `updateProperties()` sets `badge = .indicator()` when
  `hasUnreadActivity`.
- The screen is a UIKit list with two sections:
  - Follow Requests, with Approve and Decline buttons.
  - Activity, newest first. Unread items get a tinted dot.

  Tapping a person opens their Profile. Tapping a place item opens the Place screen.
  `viewDidAppear` calls `markActivitySeen()`.

### 11. Existing screens
- `TabBarController`: takes `AppContext` from `SceneDelegate` so it can be rebuilt on reset.
- `FeedViewController`: shows accepted follows plus you. Bookmark items are added, and
  `ViewHelper.makeFeedCell` gains the edit, delete, and bookmark closures.

### 12. Tests — `app/TummyTests/`
- `UserStoreTests`:
  - Following a public account is accepted. Following a private one is pending.
  - Approve, decline, cancel, unfollow, and remove follower.
  - Going public approves pending requests.
  - Handle validation and the taken-handle error.
- `ActivityItemTests`: each kind appears; no items about yourself; newest first; requests come
  back separately; a private account you don't follow is excluded; unread uses `activitySeenAt`.
- `FeedItemTests`: bookmark items are merged by date; an unapproved private account is hidden.
- `RankingStoreTests`: `updateVisit` and `deleteVisit`.
- `AppContextTests` (new):
  - `canSee` rules.
  - Friend score average and count.
  - Ranking a bookmarked place removes the bookmark. This test calls the shared helper
    `RateFlowModel` uses.

### 13. Docs
- `docs/plans/04-social-search-settings.md`: this plan.
- `docs/README.md`: the build order says plan 04 covers the social graph, editing and settings,
  search, the Place screen (the old step 4), and bookmarks.
- `product.md`:
  - Remove want-to-try from Out of scope.
  - Add Bookmarks, Activity inbox, Search sheet, and Settings sections.
  - Expand the social model with requests and removing followers.
- `architecture.md`:
  - `BookmarkStore`, `AuthStore`, `ActivityItem`, and the new `UserStore` methods.
  - Data model additions: a `bookmarks` table, `follows.created_at`/`accepted_at`, and
    `profiles.activity_seen_at`.
- `decisions.md`:
  - 25: bookmarks are in v1, visible like rankings and posted to the Feed.
  - 26: privacy is enforced by one visibility rule (`canSee` now, RLS later).

## Verification
- `xcodebuild test -project app/Tummy.xcodeproj -scheme Tummy -destination 'platform=iOS
  Simulator,name=iPhone 18 Pro' -derivedDataPath tmp/DerivedData`. All tests pass.
- In the simulator (lower Manhattan):
  - **Search:**
    - Tap the bar and type "ma". Your places, Maya, and Apple suggestions appear live.
    - Tap an Apple place: its pin is selected.
    - Submit "pizza": the pins fit the map, and List reopens the results at medium.
  - **Follow:**
    - Follow Nora (private): the button reads Requested and her profile stays locked. Cancel
      the request.
    - Unfollow a friend: their items leave the Feed and the counts update.
  - **Inbox:**
    - The bell has a dot.
    - Approve Theo and decline Ava. Theo now counts as a follower.
    - The overlap and bookmark items open the right screens. The dot clears after viewing.
  - **Bookmarks:**
    - Bookmark from the card, Feed, and Place screen. The pin changes, Want to Try lists it,
      and the Feed shows "Arvind bookmarked".
    - Rank it: the bookmark disappears.
  - **Place screen:** the three scores, your visits, Friends Who Went, and Want to Try avatars
    all show.
  - **Edit and delete:**
    - Edit a visit's notes from the Feed menu, then delete a second visit.
    - Deleting the only visit offers removal.
    - The swipe-delete in Lists asks for confirmation first.
  - **Settings:**
    - Change your handle to a taken one: an error shows.
    - Go private, then public: pending requests are approved.
    - Delete Account requires typing your handle. Sign Out resets the sample data to the Feed.
  - Dark mode and large text look right on the sheet, inbox, Place screen, and Settings.

## Out of scope
Report and block (piece 4), app icon and privacy manifest (piece 4), likes and comments,
notification pushes, real auth and a sign-in screen, avatar photos, and Beli import.
