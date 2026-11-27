# Plan 05: Add tab

> **Status: built** on branch `feature/add-tab`, branched from `main` after plan 04's branch
> was merged into it. Decisions made along the way are in the decision matrix below.

## Context

Plan 04 left search split across a SwiftUI map (`SearchMapView`), a custom bottom search bar,
and a mixed results sheet that lists places and people together. The map also felt slow with many
pins. This plan replaces the Search tab with a + "Add" tab, like Beli's add screen:
- The tab bar becomes Home, My Lists, and Profile, with a round + set apart at the trailing end.
- Tapping + opens the Add view with a Places / People switch and turns the tab bar into the
  iOS 26 system search field.
- Places runs on a new UIKit `MKMapView` with clustered pins. People gets its own suggestions and
  search.

Work happens on `feature/add-tab`, cut from `main`.

**Prototype result (done before planning):** an iOS 26 `UISearchTab` with
`image = UIImage(systemName: "plus")` sits in the separate trailing spot, VoiceOver reads its
title ("Add"), and tapping it turns the bar into the system search field, with the previous tab
collapsed on the left and × on the right. × returns to the previous tab and clears the typed text,
but the Add view controller keeps its other state. Empty `UITab` titles plus
`tab.accessibilityLabel` hide the other tabs' titles and keep their VoiceOver labels. The + can be
drawn as a filled colored circle (an always-original image) that covers the glass button and still
morphs; UIKit has no public API to tint the glass itself. Prototype diffs are in `tmp/prototype/` (not checked in).

**Done when:**
- The tab bar shows Home, My Lists, and Profile as icons only, plus a separate +. VoiceOver reads
  every tab's name.
- Tapping + shows the map with the Places panel, and the field is focused only when tapped.
- Places: chips, Recents, and Suggested Places show first. Typing shows "<query> · Search Nearby",
  ranked matches, and Apple places. Search Nearby drops pins and lists results. Picking a result
  or pin shows the floating card, and List brings the results back.
- People: Suggested for You cards and Recent people show above the field. Typing shows matches.
- Leaving and returning to + keeps the mode, the map position, the results, and the query.
- Pins on the UIKit map look like plan 04's pins and merge into count bubbles when they overlap.
- The old SwiftUI map still compiles and opens from a DEBUG-only Settings row.
- All tests pass, and every flow is checked in the simulator.

## Decision matrix

| # | Decision | Options considered | Chosen | Why | From |
| --- | --- | --- | --- | --- | --- |
| 1 | Where the plus lives | Separate round tab; regular 4th tab; full-screen modal | The tab bar becomes Home, My Lists, and Profile, plus a round + set apart at the trailing end (iOS 26 search-role tab with a custom + icon). Tapping it opens the Add view as a full tab that keeps its state | Like Beli's add screen; the + stands out. The prototype confirmed the custom icon and the VoiceOver label | Grill-me |
| 2 | Places / People switch | Floating at top; inside the search sheet | A glass segmented control floats at the top center, over the map in Places and above the content in People. The location button moves just below it on the right | The map stays full screen | Grill-me |
| 3 | Search field | One system field; system field for People only | Tapping + turns the tab bar into the iOS 26 system search field at the bottom, shared by both modes. The switch decides what it searches, and the placeholder changes ("Search places" / "Search people"). The custom map search bar goes away | One search field, native iOS 26 behavior | Grill-me |
| 4 | Unified search | Keep places and people together; split | Split: Places searches only places, and People searches only people | The switch replaces the mixed results sheet from plan 04 | Grill-me |
| 5 | Place panel chips | Categories plus cuisines; five categories only | Only the five categories (Restaurants, Bars, Bakeries, Cafes, Dessert). Tapping one runs a nearby search for it | Matches the My Lists chips | Grill-me |
| 6 | Place panel when opened | — | Apple Maps style: category chips, then Recents, then Suggested Places | User's reference screenshots | Grill-me |
| 7 | Recents and suggestions | Searches plus friends' picks; searches plus nearby Apple places | Recents: your last 10 searches and places opened from search, saved on the device, with Clear and per-row remove. Suggested Places: places friends scored highest near the map's area that you haven't ranked, mixed with your Want to Try, each showing friends' average and distance | More personal than Apple's suggestions | Grill-me |
| 8 | Typing in Places | — | First row is a general "<query> · Search Nearby". Then places you and friends ranked that match. Then Apple's place suggestions (Apple's own query suggestions are dropped, since the first row covers them) | Like Apple Maps: type "pizza" and get every pizza place nearby | Grill-me |
| 9 | Search Nearby results | — | A results list in the panel with every match dropped as a pin, rows showing name, distance · address, and score | User's third screenshot | Grill-me |
| 10 | Tapping a result or pin | Panel shows the place; panel hides and card floats | The panel hides, the pin is selected, and the floating glass card shows above the search field. A List button brings the results back | Keeps plan 04's card | Grill-me |
| 11 | People view | Cards; a vertical list | Content sits at the bottom, just above the system search field: Suggested for You as a sideways row of cards (avatar, name, @handle, a reason like "Followed by Maya and 2 others", Follow, and × to hide), then Recent people with Clear. Typing replaces both with matching people | The search field lives at the bottom in iOS 26 | Grill-me |
| 12 | Who gets suggested | Friends of friends only; plus people who follow you; plus pending requesters | First, people who follow you whom you don't follow back ("Follows you"). Then people your friends follow whom you don't, most mutual friends first ("Followed by Maya and 2 others"). Pending requesters stay in the inbox. Hidden suggestions are remembered on the device | Follow-backs are the likeliest follows; requests already have a home | Grill-me |
| 13 | Map framework | SwiftUI `Map`; UIKit `MKMapView` | A new UIKit `MKMapView` screen for Places. `SearchMapView` stays in the project but isn't used, until we confirm whether SwiftUI caused the lag | The SwiftUI map seemed slow with many pins | User |
| 14 | Pins on the UIKit map | Native views with clustering; without clustering; host the SwiftUI pin | A custom `MKAnnotationView` drawn in UIKit with the same look (category symbol in a bucket-colored circle, score, and a checkmark or bookmark badge), reused by the map, with overlapping pins merged into count bubbles | Fastest option; also fixes pins piling up in dense areas | Grill-me |
| 15 | Suggestions for a new user | Top up; only when empty; none | Each section is topped up to at least 5: Suggested Places with Apple's nearby food places, and Suggested for You with the most-followed people (never you, people you follow, or hidden ones) | A new or lightly connected user would otherwise see empty or tiny sections | Grill-me |
| 16 | Where recents are stored | Protocol with `UserDefaults`; plain `UserDefaults` type; keep across sign out | A `RecentSearchStore` protocol in `AppContext`. `UserDefaultsRecentSearchStore` keeps place recents (a query or a place), people recents, and hidden suggestions per user ID, and Sign Out and Delete Account clear them. Tests use an in-memory one. Never moves to Supabase | Matches the other stores; recents are per device, like Apple Maps | Grill-me |
| 17 | Tab titles | Show titles; hide them | Hide them: `UITab` titles are empty and `tab.accessibilityLabel` holds the name. Keeps plan 04's icons-only decision 30 | The `UITab` API shows titles by default | Grill-me |
| 18 | + color | App accent; + only; none | Plain + with the system look for now. A filled colored circle (an always-original image covering the glass button) works if we want color later | User's call | Grill-me |
| 19 | When + opens | Map first; keyboard up | Map first. `automaticallyActivatesSearch = false` turns + into a regular 4th tab with the field at the top, so it stays `true` and the Add view turns down the first automatic edit (decision 31). Tapping the field brings up the keyboard. Check a real phone for a keyboard flash | You see the map, Recents, and suggestions before typing | Grill-me, then building |
| 20 | Places panel shape | Panel above the field; list only while typing; sheet with its own field | A glass panel inside the Add view, just above the search field, with a short height (chips and a few rows, map visible) and a tall one (dragged up, or when typing). Dragging it down leaves just the chips | A presented sheet would cover the system search field | Grill-me |
| 21 | State after leaving + | Mode, map, and results; mode and map; reset | Mode, map position, and the last Search Nearby results and pins stay. The last query is put back in the field so it matches the results | × clears the field's text by default | Grill-me |
| 22 | Suggested Places order | By friends' average; nearest; Want to Try first | Places in the visible map area, sorted by friends' average, then bookmarks without a friend score (nearest first), up to 10. Apple fallback fills to 5. Updates when the map stops moving | Best-loved places first | Grill-me |
| 23 | Comparing with the old map | DEBUG Settings row; no entry point; swap in Add | In DEBUG builds, Settings gets "Old Search Map", which opens the old `SearchViewController` in a sheet (it hides its navigation bar, so a push would have no Back button). `SearchMapView`, `SearchSheetView`, `SearchBarView`, and `SearchCompleter` stay | Easy side-by-side checks without shipping it | Grill-me |
| 24 | Recent people | Profiles opened from search; plus followed from search | A person goes into Recents when you open their Profile from People search or suggestions | Mirrors place recents | Planning |
| 25 | Shared search state | Separate per mode; one model | One `@Observable` `AddSearchModel` owns mode, query, results, and selection, and the view controller pushes its query into the search controller | The system field is shared, so state must outlive mode switches and tab changes | Planning |
| 26 | Profile tab icon | Initials avatar now; generic until photos; add photos now | Your initials avatar (`AvatarView`'s look) as the Profile tab image, redrawn when your name changes. When profile photos arrive, show the photo, and fall back to the generic `person.crop.circle` icon when there's none | Makes the tab yours; photos are still out of scope | Grill-me |
| 27 | Sample user IDs | Random each launch; derived from the handle | `UUID(stableFrom:)` hashes each sample handle | Recents are keyed by user ID, so random IDs lost them on every launch | Build |
| 28 | Category chips | Text search for the category name; Apple's category lookup | `PlaceStore.places(in:category:)` uses `MKLocalPointsOfInterestRequest` filtered to the category. Dessert, which Apple has no category for, stays a text search | A text search for "Bars" from lower Manhattan returned places in Connecticut | Build |
| 29 | Suggested Places row text | Friends' average in text and badge; count in text | The badge shows the friends' average, and the text says "2 friends went · 0.4 mi", "Want to Try", or the category | The text and badge rounded 8.25 differently (8.2 and 8.3) | Build |
| 30 | Pending requesters in Suggested for You | Include; leave out | Left out, since they're already in the inbox | Matches decision 12 | Build |
| 31 | Opening + | `automaticallyActivatesSearch = false`; refuse the first edit | Refuse the first `searchBarShouldBeginEditing` after the view appears. The bar still morphs, the keyboard never starts to rise, and a tap on the field focuses it | `didPresentSearchController` was too early to drop focus | Build |
| 32 | Tall panel after leaving | — | `viewWillDisappear` sets `isEditing` to false | Leaving the tab mid-edit didn't end editing, so the panel came back tall | Build |

## How the code should be written

- Follow plan 03's and plan 04's sections of the same name. In short:
  - Schreiber style with `configViewController()`, `configCollectionView()`, and
    `configDataSource()`.
  - Long lists are collection views with `UIHostingConfiguration` cells. Simple screens and panels
    can be SwiftUI hosted in UIKit.
  - Xcode headers dated on the day the file is created, and the blank-line rule.
  - No new dependencies.
- Explain post-2022 concepts in the final summary. The new ones in this plan are `UITab` and
  `UISearchTab` (iOS 18 tab API, iOS 26 search role), `automaticallyActivatesSearch`,
  `MKMarkerAnnotationView`-style clustering with `clusteringIdentifier` and
  `MKClusterAnnotation`, and `UIGlassEffect` for UIKit glass.
- Check the UI in the simulator and keep it running. Don't commit until the user says to.

## Steps

### 1. Tab bar — `ViewControllers/TabBarController.swift`
- Switch from `viewControllers` to `tabs`: three `UITab`s (Home, My Lists, Profile) with empty
  titles and `accessibilityLabel` set, and a `UISearchTab` titled "Add" with the `plus` symbol
  and `automaticallyActivatesSearch = true`. Its provider returns a navigation controller with
  `AddViewController`.
- Profile tab image (decision 26): render `AvatarView(user:diameter:)` with `ImageRenderer` at
  28 points into an always-original `UIImage`. `UITab` has no selected image, so the system's
  selection capsule marks it as selected.
  `updateProperties()` (observation tracking) redraws it when `currentUser` changes. A comment
  says to switch to the profile photo, falling back to `person.crop.circle`, once photos exist.
- Keep `makeTab`'s role as a small helper that builds a `UITab` from a root view controller.
- `automaticallyActivatesSearch` stays `true` (decision 19). `AddViewController` turns down the
  first `searchBarShouldBeginEditing` after it appears, so the map shows first (decision 31).

### 2. Recents — `Stores/RecentSearchStore.swift` (new)
- `protocol RecentSearchStore: AnyObject, Observable`:
  - `places: [RecentPlaceSearch]`, where `RecentPlaceSearch` is `.query(String)` or
    `.place(Restaurant, PlaceCategory)`, newest first, capped at 10, deduplicated.
  - `people: [User.ID]`, newest first, capped at 10.
  - `hiddenSuggestions: Set<User.ID>`.
  - `add(_:)`, `remove(_:)`, `clearPlaces()`, `clearPeople()`, `hide(_:)`, and `clearAll()`.
- `UserDefaultsRecentSearchStore(userID:defaults:)` encodes each list as JSON under a key that
  includes the user ID. Tests pass their own `UserDefaults(suiteName:)`.
- `AppContext` gains `recentSearchStore`, plus `signOut()` and `deleteAccount()`, which clear it
  before calling `AuthStore`. Settings calls those.

### 3. Suggestions — `Stores/AppContext.swift` (or `AppContext+Suggestions.swift`)
- `suggestedPeople(limit:)` returns `[PersonSuggestion]` (`user` and `reason`):
  - Followers you don't follow back, with "Follows you".
  - Then friends-of-friends ranked by mutual count, with "Followed by Maya" or "Followed by Maya
    and 2 others".
  - Then the most-followed people to top up to 5.
  - Never you, people you follow or requested, or hidden ones. Private accounts are allowed
    (Follow sends a request).
- `suggestedPlaces(in region:, fallback: [Place])` returns `[PlaceSuggestion]` (`summary`,
  `friendScore`), as decision 22 describes. It excludes places you've ranked and uses
  `friendScore(for:)` and `bookmarks(of:)`.
- `rankedMatches(for query:)`: your and friends' ranked places whose name matches, reusing the
  filter `SearchSheetView` has today (move it to `AppContext` so both use it).
- `matchingPeople(for query:)`: name or handle matches, reusing `SearchSheetView`'s people filter.

### 4. Map pins — `Views/Map/` (new)
- `PlaceAnnotation: NSObject, MKAnnotation` wraps a `PlaceSummary`.
- `PlacePinAnnotationView: MKAnnotationView` draws plan 04's `PlacePinView` look in UIKit: a white
  capsule with a shadow, the category symbol in a bucket-colored circle, the score in bold
  monospaced digits, and the checkmark or bookmark badge. It sets `clusteringIdentifier =
  "place"` and scales to 1.2 when selected. Bucket colors come from a new `Bucket.uiColor`.
- `PlaceClusterAnnotationView`: a round count bubble. Tapping it zooms to show its members.
- Both are registered with `register(_:forAnnotationViewWithReuseIdentifier:)` and reused.

### 5. Places map — `ViewControllers/Add/PlacesMapViewController.swift` (new)
- An `MKMapView` filling the view, with points of interest excluded, the user location shown, and
  a location button and compass placed below the mode switch on the right. Plan 04's "Location
  Off" button carries over.
- Pins come from the same rule as `SearchMapView.pins`: results, or nearby places plus your ranked
  and bookmarked ones. Annotations are diffed by place ID so unchanged pins aren't rebuilt.
- `regionDidChangeAnimated` loads nearby places through `context.placeStore` (same zoom guard as
  today) and refreshes Suggested Places.
- Selecting a pin selects it in `AddSearchModel` and shows the card. Deselecting brings the panel
  back.

### 6. Add screen — `ViewControllers/Add/AddViewController.swift` (new)
- Owns `AddSearchModel` (`@Observable`): `mode`, `query`, `nearbyResults: [Place]?`,
  `submittedQuery`, `selectedID`, and `panelHeight`.
- A `UISearchController` as `navigationItem.searchController`, with `searchResultsUpdater` feeding
  `model.query` and the placeholder following `mode`. `viewWillAppear` puts back
  `submittedQuery` (decision 21). The navigation bar is hidden, as in `SearchViewController`.
- A floating glass `UISegmentedControl` (Places / People) at the top center.
- Children: `PlacesMapViewController` (Places), `PeopleSearchViewController` (People), and the
  Places panel. Switching modes shows one and hides the other; neither is torn down.
- Pushes the Place screen, Profile, and rate flow with the existing
  `UIViewController+Navigation` helpers (`showPlace`, `showProfile`, `presentRateFlow`).

### 7. Places panel — `Views/Add/PlacesPanelView.swift` (new, SwiftUI, hosted)
- A glass panel above the search field with a drag handle and two heights (decision 20).
- Not typing: `CategoryChipsView` without "All" (tapping a chip runs a nearby search for that
  category), then Recents (Clear and swipe-to-remove), then Suggested Places rows (name, friends'
  average, and distance).
- Typing: the "<query> · Search Nearby" row, ranked matches, then Apple place completions from
  `SearchCompleter` with `resultTypes = .pointOfInterest` only.
- After Search Nearby: result rows with name, distance · address, and score.
- Picking a row or pin hides the panel and shows `PlaceCardView` above the field, with a List
  button that brings the results back. Searches and places opened from search go into Recents.
- Reuse `SearchMapView`'s completion resolving (`select(_ completion:)`) and the fit-to-results
  math, moved into `AddSearchModel` so the old view keeps its own copy untouched.

### 8. People — `ViewControllers/Add/PeopleSearchViewController.swift` (new)
- Not typing: content pinned to the bottom above the field. Suggested for You is a horizontal
  row of `SuggestedPersonCardView`s (new: avatar, name, @handle, reason, `FollowButton`, and × to
  hide), then Recent people as `PersonCellView` rows with Clear.
- Typing: a collection view of `PersonCellView` rows from `matchingPeople(for:)`.
- Tapping a person adds them to Recents and calls `showProfile`.

### 9. Old search — kept but unused
- `SearchViewController`, `SearchMapView`, `SearchSheetView`, `SearchBarView`, `SearchCompleter`,
  and `PlacePinView` stay unchanged apart from moved helpers they share.
- `SettingsView` gets a `#if DEBUG` "Developer" section with "Old Search Map", which pushes
  `SearchViewController` in a sheet through a new closure passed from `ProfileViewController`.

### 10. Sample data — `SampleData/sample_users.json`
- Add about 5 users followed by your friends with different mutual counts, and one who follows
  you whom you don't follow back, so both suggestion kinds and the reasons show.

### 11. Tests — `app/TummyTests/`
- `RecentSearchStoreTests` (new): cap at 10, newest first, dedup, remove, clear, hide, and per-user
  keys with an isolated `UserDefaults(suiteName:)`.
- `SuggestionTests` (new): follow-backs first, mutual-count order and reasons, exclusions (you,
  following, requested, hidden), and top-up to 5. Suggested Places order, the 10 cap, excluding
  your ranked places, and the Apple fallback.
- `SuggestionTests` also covers the ranked and people matches moved out of `SearchSheetView`.

### 12. Docs
- `docs/plans/05-add-tab.md`: this plan.
- `docs/README.md`: add step 5 (Add tab) to the build order and renumber the rest.
- `product.md`: the navigation table replaces Search with Add, and the Search sheet section
  becomes Add (Places and People).
- `architecture.md`: `RecentSearchStore`, the UIKit map and pin views, and the `UITab` tab bar.
- `decisions.md`: the tab bar uses an iOS 26 search-role tab for Add.
- Plan 04: decision 30's icons-only rule still holds; note the new mechanism in plan 05 only.

## Verification
- `xcodebuild test -project app/Tummy.xcodeproj -scheme Tummy -destination 'platform=iOS
  Simulator,name=iPhone 18 Pro' -derivedDataPath tmp/DerivedData`. All tests pass.
- In the simulator (lower Manhattan):
  - **Tab bar:** icons only, a separate +, your initials avatar on Profile (updated after
    Edit Profile), and VoiceOver labels for all four (checked with the
    Xcode accessibility hierarchy).
  - **Open:** tap + and the map and panel show without the keyboard. Tap the field and it focuses.
  - **Places:** tap Bakeries for a nearby search. Type "pizza": the Search Nearby row, ranked
    matches, and Apple places. Submit: pins and the results list. Tap a pin: the card, then List.
  - **Clusters:** zoom out until pins merge into count bubbles; tap one to zoom in.
  - **Recents:** searches and opened places appear, Clear and swipe-remove work, and they survive
    a relaunch but not Sign Out.
  - **People:** suggestion cards with reasons, × hides one (stays hidden after relaunch), Follow
    works, typing shows matches, and an opened profile shows in Recent people.
  - **Keep state:** leave with ×, come back: the mode, map, results, and query are still there.
  - **Old map:** Settings → Old Search Map opens the SwiftUI map in a DEBUG build.
  - Dark mode and large text look right on the panel, cards, and People view.

## Out of scope
Coloring the + (decision 18), profile photos (decision 26), cuisine chips, Apple query
suggestions, syncing recents, and any Supabase work.
