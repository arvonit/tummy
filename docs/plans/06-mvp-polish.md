# Plan 06: MVP polish

> **Status: built** on `feature/mvp-polish`, branched from `main` after plan 05 was merged
> into it. Decisions made along the way are in the decision matrix below.

## Context

The MVP needs everything outside Supabase and auth:
- A simpler ranking model: visits go away. Each place has one ranking, and going again means
  re-ranking it.
- Report and block, which Apple requires for apps with user-generated content.
- Profile photos.
- The Beli import.
- App Store assets: icon, launch screen, and privacy manifest.
- The + opens the Add view as a full-screen card that zooms out of the + and drags down to close,
  with its search field at the bottom, instead of turning the tab bar into a search field.

Push notifications move to the backend work, and the + place picker is dropped because the Add
tab already does that job.

**Done when:**
- Tapping + zooms the Add view out of the button. The X or a drag down from the top strip closes
  it back into the +, drags on the map pan the map, and reopening keeps the mode, map, and
  results. The search field is at the bottom, unfocused when the view opens.
- `Visit` is gone. Each place has one ranking with its notes, dishes, and photos.
- Rank on a ranked place reads "Re-rank", always runs the comparisons, and moves its Feed item to
  the top as "re-ranked". Re-ranks never show in the activity inbox.
- Edit changes notes, dishes, and photos without moving anything in the Feed.
- Blocking someone unfollows both ways and hides each of you from the other in the Feed, search,
  suggestions, profiles, the Place screen, and the inbox. Settings lists blocked accounts for
  unblocking.
- Rankings and profiles can be reported with a reason. A reported ranking disappears for you, and
  you're offered Block.
- Edit Profile can choose and remove a photo. It shows everywhere `AvatarView` does and on the
  Profile tab, which falls back to `person.crop.circle`.
- On an empty account, My Lists offers "Rank a Place" and "Import from Beli", and Settings offers
  the import.
- A Beli CSV is matched to MapKit places, reviewed, and imported in Beli-score order, with one
  "imported N places" Feed item. Once you have a ranking, the import is unavailable.
- The app has a placeholder icon (light, dark, and tinted), a `UILaunchScreen` with no
  storyboard, and a privacy manifest.
- All tests pass, every flow is checked in the simulator, and the docs match.

## Decision matrix

| # | Decision | Options considered | Chosen | Why | From |
| --- | --- | --- | --- | --- | --- |
| 1 | Scope | Remove visits; report and block plus App Store assets; Beli import; + place picker and avatars; push notifications | Everything except push notifications | Pushes need APNs and a server, so they come with the backend | Grill-me |
| 2 | Visit data | Fields on `Ranking`; drop notes and photos; a separate 1:1 `Review` | `Visit` is removed. `Ranking` gets `notes`, `dishes`, and `photos`. Editing replaces them, with no history | Simplest model that keeps the Feed's content | Grill-me |
| 3 | Re-ranks in the Feed | Move up as "re-ranked"; stay put; move up as "ranked" | One Feed item per ranking. `Ranking` gets `rankedAt` and `updatedAt`. The Feed sorts by the later one and reads "re-ranked" when they differ, with the new score | Friends see the change without duplicate items | Grill-me |
| 4 | Re-rank flow | Always compare with a separate Edit; comparisons optional | Rank on a ranked place reads "Re-rank": details prefilled, then comparisons always run. The … menu keeps Edit (notes, dishes, and photos, with no Feed bump) and Remove from Lists | Re-ranking means changing the rank. Editing text shouldn't count as one | Grill-me |
| 5 | Visit date | Drop the picker; keep a "went on" date | The date picker is removed. `rankedAt` and `updatedAt` are set automatically. The import sets `rankedAt` from the file | Feed dates are always real, and the sheet has one less field | Grill-me |
| 6 | Activity for re-ranks | First rankings only; re-ranks too | Only first rankings (and bookmarks) notify | Keeps the inbox quiet | Grill-me |
| 7 | Blocking | Mutual hide plus unfollow; one-way mute | Removes follows both ways and hides both people from each other everywhere (Feed, search, profiles, Place screen friends, and the inbox) through `canSee`. They aren't told. Settings gets Blocked Accounts for unblocking, which doesn't restore follows | Apple's expectation and Beli's behavior, and it maps onto RLS | Grill-me |
| 8 | Reporting | Rankings and profiles; profiles only; plus an email fallback | Report a ranking or a profile with a reason (spam, inappropriate photos, harassment, or other). A `ModerationStore` protocol keeps reports in memory for now. Reported items hide for you at once, and afterward you're offered Block | Covers Apple's content-reporting rule, and Supabase swaps in later | Grill-me |
| 9 | App icon | Placeholder now; user provides it | A generated 1024 px placeholder (a glyph on the accent color) with light, dark, and tinted variants. A real Icon Composer icon is a follow-up | TestFlight needs an icon now | Grill-me |
| 10 | Launch screen and privacy manifest | — | `UILaunchScreen` with the system background. `PrivacyInfo.xcprivacy`: no tracking, the UserDefaults reason (CA92.1), and the collected data (name, photos, and coarse location) | Mechanical requirements | Planning |
| 11 | Import bucket cutoffs | Beli's ranges; a bucket column in the file | 6.8 and up is Liked it, 3.4 to 6.7 is It was fine, and below 3.4 is Didn't like it. Within a bucket, a higher Beli score ranks higher, and ties keep file order | Beli scores come from these buckets | Grill-me |
| 12 | Import file format | CSV only; CSV and JSON | CSV with `name`, `address`, `category`, `score`, `notes`, and an optional `date`, picked with the Files importer | One parser covers spreadsheets and exporters | Grill-me |
| 13 | Import matching | Auto-match and review all; confirm every row | One `MKLocalSearch` per row. The top hit is auto-accepted when its name is close and it's within about 300 m. The review screen lists rows as Matched, Needs Review, or Skipped, and any row can be re-searched or skipped | Fast for hundreds of rows and still correctable | Grill-me |
| 14 | Import with existing rankings | Interleave by score; import below existing; only on an empty account | Import is offered only before you've ranked anything | No merge logic, and it's a day-one feature | Grill-me |
| 15 | Import entry point | Empty My Lists plus Settings; Settings only | A button in the empty My Lists state and a Settings row that's disabled, with an explanation, once you have a ranking | Easy to find on day one | Grill-me |
| 16 | Imports in the Feed | Hide them; one summary item; post them all | One "X imported N places from Beli" Feed item. Imported rankings don't post their own items or notify. Re-ranking one later posts normally | Friends learn about it without a flood | Grill-me |
| 17 | + place picker | Drop it; build a sheet picker | Dropped. The Add tab is the picker, and My Lists' empty state gets "Rank a Place", which switches to it | A second + would duplicate the Add tab | Grill-me |
| 18 | Profile photos | Auto square crop; crop and zoom UI; add the camera | Choose Photo and Remove Photo in Edit Profile with `PhotosPicker`, center-cropped to a square and downscaled to 512 px JPEG `Data` on `User`. `AvatarView` shows it with an initials fallback, and the Profile tab shows it with a `person.crop.circle` fallback (plan 05, decision 26) | Simplest, and it works for most portraits | Grill-me |
| 19 | Packaging | One ordered plan; split in two | One plan, built in order: remove visits, report and block, avatars, Beli import, then App Store assets, with a build-and-check stop after each | Import and the Feed depend on the new ranking model | Grill-me |
| 20 | Marking imports | `isImported` flag; `importedAt` date | `Ranking.importedAt: Date?`. The summary item is dated by it, and an imported ranking posts again once `updatedAt` passes it | The summary item needs a date, and one field covers both | Planning |
| 21 | Matching pace | Four rows at a time; one row at a time | One row at a time, about 1.3 seconds apart, with a progress bar | MapKit throttles an app at about 50 requests a minute, and each row makes two (geocode and search) | Building |
| 22 | Which result to accept | Top hit only; first of the top 3 | The first of Apple's top 3 results whose name matches and that's within 300 m | The top hit alone missed places Apple ranked second | Building |
| 23 | Rank button for ranked places | Same + icon; a re-rank icon | `RankButton` shows `arrow.up.arrow.down.circle` with the label "Re-rank" once you've ranked the place, everywhere the + showed | Says what the button will do | Building |
| 24 | Trying the import on sample data | Sign Out only; a debug row | A DEBUG-only Settings row, Remove All My Rankings | Sample data always starts with rankings, so the import was unreachable | Building |
| 25 | Profile header for blocks | One message; who blocked whom | "You blocked @x" with Unblock when you blocked them; a neutral "No places to show" when they blocked you | The blocked person isn't told | Building |
| 26 | How the + opens Add | Keep the search tab and intercept; a custom floating button | Keep the `UISearchTab` for its set-apart placement. `tabBarController(_:shouldSelectTab:)` returns false and presents the Add view instead | Same look, no custom tab bar work | Grill-me |
| 27 | Add transition | System zoom; custom transition; large sheet | UIKit's zoom transition from the + (found in the tab bar by its "Add" label, with a fallback anchor) and its built-in drag to dismiss | Native animation and dismissal with little code | Grill-me |
| 28 | Where a drag dismisses | Top strip and People list; anywhere; X only | Only from the top strip (around the switch and the X) and from People's results when scrolled to the top. A clear strip view covers the top of the map so the map doesn't take those drags | The map keeps its pan gestures | Grill-me |
| 29 | Bottom search field | System toolbar field; custom bar | The same `UISearchController` placed in the bottom toolbar through `searchBarPlacementBarButtonItem` | Native look and keyboard handling | Grill-me |
| 30 | State between visits | Keep state, clear query; keep everything; start fresh | One `AddViewController` kept by `TabBarController`. Closing drops unsearched typing; mode, map, and results stay | Same as plan 05 | Grill-me |
| 31 | Opening a place or person | Push inside Add; dismiss, then push | Close the Add view, then push in the tab underneath | User's call | Grill-me |
| 32 | Field focus on open | Unfocused; focused | Unfocused: the map and suggestions show first | Same as plan 05, decision 31 | Grill-me |
| 33 | `automaticallyActivatesSearch` | On; off | On. Turning it off moves the + into the regular tab group, and with selection intercepted it never activates search | Keeps the set-apart + | Building |

## How the code should be written

- Follow plan 03's and plan 04's sections of the same name. In short:
  - Schreiber style with `configViewController()`, `configCollectionView()`, and
    `configDataSource()`.
  - Long lists are collection views with `UIHostingConfiguration` cells. Simple screens and sheets
    (Blocked Accounts and the import) can be SwiftUI hosted in UIKit.
  - Xcode headers dated on the day the file is created, and the blank-line rule.
  - No new dependencies. The project uses synchronized folders, so new files need no project
    edits.
- Build in decision 19's order and stop after the visits removal (steps 1–5), report and block
  (6–7), avatars (8), the import (9–10), and App Store assets (11) to build, test, and check in
  the simulator.
- Explain post-2022 concepts in the final summary. The new ones in this plan are
  `contentUnavailableConfiguration`, `.fileImporter`, the privacy manifest, and iOS 26's
  `MKGeocodingRequest` (if used).
- Check the UI in the simulator and keep it running. Don't commit until the user says to.

## Steps

Paths are under `app/Tummy/` unless noted.

### 1. Models — `Models/`
- Delete `Visit.swift`. Move `Visit.relativeDay` to `Utilities/Date+RelativeDay.swift`
  (`date.relativeDayText`) for `FeedCellView` and `ActivityCellView`.
- `Ranking`: add `notes = ""`, `dishes: [String] = []`, `photos: [Data] = []`, `rankedAt: Date`,
  `updatedAt: Date`, and `importedAt: Date? = nil` (decision 20). Add
  `isReRanked: Bool { updatedAt > rankedAt }`.
- `FeedItem`:
  - `case ranking(ScoredRanking)` replaces `.visit`. There's one item per ranking, dated
    `updatedAt`, and its verb is "re-ranked" when `isReRanked`, otherwise "ranked".
  - Imported rankings are skipped unless `updatedAt > importedAt`.
  - New `case imported(count: Int, date: Date)`, one per user, dated by `importedAt`.
- `ActivityItem`: `firstVisitDates` becomes `ranking.rankedAt`, skipping imported rankings, so
  re-ranks never notify (decision 6).
- `User`: add `var photo: Data? = nil` (decision 18), and `Block` (`blockerID`, `blockedID`,
  `createdAt`).
- New `Report.swift`:
  - `ReportTarget` is `.ranking(Ranking.ID)` or `.user(User.ID)`.
  - `ReportReason` is spam, inappropriate photos, harassment, or other.

### 2. Stores — `Stores/`
- `RankingStore`:
  - Drop `visits`, `addVisit`, `updateVisit`, and `deleteVisit`.
  - `rank(_:category:bucket:at:by:details:)` takes a small `RankingDetails` (notes, dishes, and
    photos). A first ranking sets `rankedAt = updatedAt = .now`. A re-rank keeps `id`,
    `rankedAt`, and `importedAt`, and sets `updatedAt = .now`.
  - New `updateDetails(_:_:)` changes only the details, with no `updatedAt` bump.
  - New `importRankings(_:)`, which requires an empty account.
- `UserStore`:
  - `blocks`, `block(_:)` (removes follows both ways, including pending), `unblock(_:)` (restores
    nothing), and `isBlocked(between:and:)`.
  - `updateProfile(name:handle:isPrivate:photo:)`.
- New `ModerationStore.swift`: `protocol ModerationStore: AnyObject, Observable` with `reports`
  and `report(_:reason:)`, and `SampleModerationStore` in memory. `AppContext` gains
  `moderationStore`.
- `AppContext`:
  - `canSee` returns false when either user blocked the other.
  - Drop `visits(of:)` and `latestVisit(of:)`.
  - `feedItems` and `friendRankings` skip reported rankings.
  - Followers and following lists and counts skip blocked users.
- `AppContext+Search.swift`: `matchingPeople` and `suggestedPeople` (including the popular
  fallback) skip blocked users.

### 3. Sample data — `SampleData/`
- `RankingEntry` drops `visits` for optional top-level `daysAgo`, `updatedDaysAgo`, `notes`, and
  `dishes`.
- `sample_rankings.json`: flatten each `visits` array, keeping the latest notes and dishes. Via
  Carota gets `daysAgo` 9 and `updatedDaysAgo` 1 to seed a re-ranked item.

### 4. Rate flow — `Views/Rate/`
- `RateFlowModel`:
  - Remove `editingVisit`, `visitDate`, `reRank`, `isSameList`, `addVisit`, and `makeVisit`.
  - `init(editing: ScoredRanking)` prefills the details. `init(summary:)` prefills them for a
    re-rank.
  - `confirmDetails()` always runs the comparisons. `saveEdit()` calls `updateDetails`.
  - Move `downscaled(_:)` to `Utilities/ImageScaling.swift`, next to a new
    `squareThumbnail(_:side:)`.
- `RateDetailsView`: remove the Re-rank toggle, `dateRow`, and `dateChip`. The title is "Edit"
  when editing. The primary button reads "Re-rank" when `existing != nil`, as do the Rank buttons
  on the place card, the Place screen, and Feed cells.

### 5. Place screen, Feed, and editing
- `PlaceView`:
  - "Your Visits" becomes "Your Notes" (photos, notes, and dishes).
  - The toolbar menu has Edit and Remove from My Lists.
  - `Actions` replaces `onEditVisit` and `onDeleteVisit` with `onEdit`.
  - Friend rows read `ranking.notes`.
- `FeedCellView` and `ViewHelper.makeFeedCell`: your items' menu has Edit and Remove from My
  Lists. A new import cell shows "X imported N places from Beli".
- `UIViewController+Navigation`: `presentEdit(_:)`. Delete `confirmDeleteVisit`. The
  `confirmRemoveRanking` message stops counting visits.
- Wire up `FeedViewController` and `ProfileViewController`. Fix the Settings and Edit Profile copy
  that mentions visits.

### 6. Report and block UI
- `UIViewController+Navigation`:
  - `presentReport(_:user:)` shows a reasons action sheet, then a "Thanks for reporting" alert
    with "Block @x" and "Done".
  - `confirmBlock(_:)` reuses `confirm(...)`.
- Entry points:
  - The `FeedCellView` menu on others' items: Report and Block @x.
  - `ProfileViewController.configViewController`: for other users, an ellipsis bar button menu
    with Report @x and Block or Unblock.
  - PlaceView "Friends Who Went" rows: a `.contextMenu` with Report.
- `ProfileHeaderView` gets a blocked state ("You blocked @x" with Unblock). `FollowButton` hides
  for blocked users.
  - Users are never removed from `users`, because `ProfileViewController.user` force-unwraps.
- `Views/Add/PeopleSuggestionsView`: recent people skip blocked users.

### 7. Settings — `Views/Settings/`
- `SettingsView`'s Account section gets:
  - "Blocked Accounts", which pushes a new `BlockedAccountsView` list with an Unblock button on
    each row.
  - "Import from Beli" (step 10).

### 8. Profile photos
- `EditProfileView`: a top section with the avatar at 96 points, a `PhotosPicker` ("Choose
  Photo"), and "Remove Photo". Picked data goes through `squareThumbnail(_:side: 512)`.
- `AvatarView`: shows the photo, scaled to fill and clipped to a circle, with initials as the
  fallback.
- `TabBarController.updateProperties`: the rendered avatar when there's a photo, otherwise
  `person.crop.circle`. Remove the TODO.

### 9. Beli import — `Import/` (new)
- `BeliCSV.swift`: an RFC 4180 parser (quoted fields, escaped quotes, and CRLF).
  - It produces `[BeliRow]` with `name`, `address`, `category`, `score`, `notes`, `date`, and
    `line`.
  - Headers are case-insensitive, and missing required columns throw an error that names them.
  - Category accepts Tummy's names and Beli's ("Coffee & Tea" and "Ice Cream & Dessert").
  - `bucket` uses the cutoffs from decision 11.
- `BeliImportModel.swift` (`@Observable`):
  - For each row, geocode the address (`PlaceStore.coordinate(of:)`, using iOS 26's
    `MKGeocodingRequest`), then `placeStore.search(name, in:)` around it. Rows run one at a time
    with progress (decision 21).
  - Auto-accept the first of the top 3 results whose names contain each other and that's within
    300 m (decision 22).
  - Each row is `.matched(Place)`, `.needsReview([Place])`, or `.skipped(reason)`. Rows with no
    score or a bad category start as Needs Review.
  - The CSV's category wins over MapKit's, since dessert has no Apple category.
  - `makeRankings()` groups rows by category and bucket and sorts them by score, descending (ties
    keep file order). It sets `position = count - 1 - index`, as in `SampleData.swift:187`.
  - It sets `rankedAt` from the file or to now, and `importedAt` and `updatedAt` to now.
  - It reuses an existing `Restaurant` by `mapItemID`, as `RateFlowModel.rank()` does.

### 10. Import UI and entry points
- `Views/Import/BeliImportView` is a sheet with its own `NavigationStack`:
  1. An intro with the columns, a short guide to getting the file, and "Choose CSV"
     (`.fileImporter`, `.commaSeparatedText`).
  2. Matching progress.
  3. A review list (Matched, Needs Review, and Skipped). Tapping a row opens a search to pick a
     place or skip it. Import shows the count.
  4. Done.
- `ListsViewController`: in Been mode, when it's your list and you have no rankings, set
  `contentUnavailableConfiguration` with "Rank a Place" and "Import from Beli". Refresh it in
  `updateProperties`.
- `TabBarController`: keep `addTab` like `profileTab`, and add `showAdd()` for "Rank a Place".
- `SettingsView`: "Import from Beli", disabled with a footer once you have a ranking.

### 11. App Store assets
- **Icon:** a throwaway Swift script in `tmp/` renders three 1024 px PNGs: a white `fork.knife` on
  the accent color, a dark variant, and a tinted (grayscale) variant. Put them in
  `Assets.xcassets/AppIcon.appiconset` and add their filenames to `Contents.json`.
- **Launch screen:**
  - Remove `INFOPLIST_KEY_UILaunchStoryboardName` from `app/Tummy.xcodeproj/project.xcproj`.
  - Add an empty `UILaunchScreen` dict to `Info.plist`.
  - Delete `Base.lproj/LaunchScreen.storyboard`.
- **New `PrivacyInfo.xcprivacy`:**
  - `NSPrivacyTracking` false.
  - UserDefaults API with reason `CA92.1`.
  - Collected data: name, photos, coarse location, and other user content. Each is linked to the
    user, not used for tracking, and for app functionality.

### 11b. Add view — `TabBarController`, `ViewControllers/Add/`
- `TabBarController` is its own delegate. Selecting the + returns false and presents a lazily
  made `UINavigationController(AddViewController)` with `.zoom` from the + button.
  `interactiveDismissShouldBegin` asks `AddViewController.allowsDragToDismiss(at:)`.
- `AddViewController`: a glass X at the top right, a clear drag strip over the top of the map,
  and the search field in the bottom toolbar. Opening a place or person goes through
  `openInCurrentTab`, which closes the view and pushes in the selected tab.

### 12. Tests — `app/TummyTests/`
- `TestFixtures`: `makeRanking` gets `daysAgo` and `updatedDaysAgo`. Delete `makeVisit`.
- `FeedItemTests`: ranked vs re-ranked, sorting by `updatedAt`, imports collapsing into one item,
  and an imported ranking posting after a re-rank.
- `RankingStoreTests`:
  - A re-rank keeps the ID and `rankedAt` and bumps `updatedAt`.
  - `updateDetails` doesn't bump `updatedAt`.
  - `importRankings` works.
- `ActivityItemTests`: dates come from `rankedAt`, re-ranks and imports don't notify.
- `UserStoreTests`:
  - Block removes follows both ways, and unblock doesn't restore them.
  - `updateProfile` saves and clears the photo.
- `AppContextTests`: blocking hides people both ways in the Feed, search, suggestions, and
  followers. A reported ranking leaves the Feed.
- `SuggestionTests`: new initializers.
- New `BeliCSVTests`: quoting, header case, Beli category names, the 6.8 and 3.4 cutoffs, and
  missing columns.
- New `BeliImportModelTests`: `makeRankings` ordering, positions, and dates, using matched rows
  and no MapKit.

### 13. Docs
- `docs/plans/06-mvp-polish.md`: this plan, replacing the draft.
- `docs/README.md`: step 6 becomes plan 06 (MVP polish). Supabase becomes step 7, and the old
  steps 7 and 8 fold into plan 06.
- `product.md`:
  - Core loop, What gets ranked (one entry per place, re-rank to change it), Navigation's Home
    row, the Place screen, and Editing.
  - A new Safety section for report and block, and profile photos.
  - Importing from Beli: CSV only, the cutoffs, empty accounts only, and one Feed summary.
  - Out of scope: push notifications move to the backend.
- `architecture.md`:
  - The `RankingStore` excerpt and the FeedItem text.
  - The data model: `rankings` gains notes, dishes, `ranked_at`, `updated_at`, and
    `imported_at`. `visits` and `visit_photos` give way to `ranking_photos`. Add `blocks` and
    `reports`, and `ModerationStore`.
- `rating-system.md`: re-ranking always compares, and imports assign positions by Beli score.
- `decisions.md`:
  - A new row, "One ranking per place, no visits", reversing #4–#6.
  - A row for block via `canSee`.
  - Cross-reference #24 to the import's format.

## Verification
- `xcodebuild test -project app/Tummy.xcodeproj -scheme Tummy -destination 'platform=iOS
  Simulator,name=iPhone 18 Pro' -derivedDataPath tmp/DerivedData`. All tests pass after each
  stop.
- In the simulator:
  - **Rank and re-rank:**
    - Rank a new place, and it tops the Feed as "ranked".
    - Re-rank it: the details are prefilled, the comparisons run, the item reads "re-ranked" with
      the new score, and the inbox doesn't change.
    - Via Carota shows as re-ranked from sample data.
  - **Edit and remove:**
    - Edit notes and photos from the Feed and the Place screen. The Feed order stays the same.
    - Remove from My Lists asks first.
  - **Block:**
    - Block a followed user from their profile. They leave the Feed, search, People suggestions,
      recents, and followers, and their profile shows the blocked header.
    - Unblock them in Settings, and they stay unfollowed.
  - **Report:** report a Feed item. It disappears and the Block prompt shows. Report a profile
    from its menu.
  - **Photos:** choose and remove a profile photo. Check the Feed, the Profile header, People
    cells, and the tab icon.
  - **Import:**
    - Sign Out for a fresh session, then remove your rankings (add a DEBUG "Start Empty"
      Settings row if that's tedious). My Lists shows the empty state, and "Rank a Place" opens
      the Add tab.
    - Import `tmp/beli-sample.csv` (about 15 Manhattan places, including one misspelled row and
      one bad category). Fix the rows in review, then import.
    - Lists follow Beli-score order, the Feed shows one "imported N places" item, and the
      Settings row is now disabled.
  - **Assets:** the icon shows in light, dark, and tinted. The app launches without the
    storyboard.
  - Dark mode and large text look right on the new sheets and the empty state.

## Out of scope
Push notifications, a real Icon Composer icon (decision 9), a photo crop UI and the camera
(decision 18), merging an import into existing rankings (decision 14), JSON import (decision 12),
the + place picker (decision 17), likes and comments, and any Supabase work.
