# Product

## Core loop

1. A user visits a place and opens the rate flow.
2. They pick its category (see below) and a bucket: **Liked it**, **It was fine**, or
   **Didn't like it**, and can add notes, dishes, and photos on the same sheet.
3. They answer a few "Which did you like more?" comparisons against places already in that
   category's bucket, which inserts the new place into that ranked list.
4. Every place's score is derived from its position on a bell curve (see
   [rating-system.md](rating-system.md)).
5. Friends see the new ranking and its notes and photos in their feed.

## What gets ranked

Places, each in one of five **categories**, which work like Beli's:

| Category | Covers |
| --- | --- |
| Restaurants | Sit-down and casual meals |
| Bars | Cocktail, wine, and beer bars |
| Bakeries | Bread, pastries, and bagels |
| Cafes | Coffee and tea (Beli calls this "Coffee & Tea") |
| Dessert | Ice cream and sweets (Beli calls this "Ice Cream & Dessert") |

**Each category is its own ranked list.** A new bakery is only compared against other bakeries,
and its score comes from its position among bakeries. Comparing a croissant spot with a steakhouse
would be meaningless.

Each user has exactly one ranked entry per place. Dishes are free-text tags on a ranking, not ranked
items. Ranking dishes is a possible future feature.

A ranked entry has:

- Notes (optional free text)
- Dish tags (optional)
- Up to 5 photos (optional)
- When it was first ranked and when it was last re-ranked

Going back to a place means **re-ranking** it: the details are prefilled, the comparisons run
again, and the Feed item moves to the top as "re-ranked." It never creates a duplicate ranking.
Changing only notes, dishes, or photos is **Edit**, which doesn't move anything in the Feed.

## Navigation

A `UITabBarController` with three tabs plus a round + set apart at the trailing end. Tabs show
icons only (their names stay as VoiceOver labels), and Profile shows your avatar:

| Tab | Contents |
| --- | --- |
| **Home** | The Feed: recent rankings, re-ranks, and bookmarks from people you follow, newest first, with "Tummy" centered in the bar. Your own items read "You ranked…". A bell opens the activity inbox |
| **My Lists** | Been (your ranked places with scores) and Want to Try (your bookmarks). Scrolling chips filter by category (All merges every list, sorted by score) |
| **Profile** | Your stats, score distribution, followers, Been and Want to Try, and a gear for Settings |
| **+ (Add)** | Not a destination: tapping it zooms a full-screen Add view out of the +. An X in the top right or a drag down from the top closes it back into the +, and it reopens where you left off. The search field sits at the bottom. A Places / People switch floats at the top. **Places** is a full-screen map with clustered pins and a panel above the field: category chips, Recents, and Suggested Places, then "Search Nearby", ranked matches, and Apple places as you type. Picking a result or pin shows a card for opening, ranking, or bookmarking it. Opening a place or person closes the Add view and shows it in the tab underneath. **People** shows Suggested for You cards and Recent people, then matching people as you type |

**Rating** is a modal flow, not a tab. It starts from a restaurant (map pin, search result, or
detail page) or from a Feed item. A `+` button in Feed and My Lists, which needs a place picker,
is deferred.

## Social model

- Beli-style: accounts are **public by default** and follows are one-way.
- A user can make their account **private**. Follows of a private account become requests that
  need approval, and only approved followers see that user's list, notes, and photos.
- The feed is reverse-chronological, built from accounts you follow.
- Follow buttons read Follow, Follow Back, Requested (tap to cancel), or Following (tap to
  unfollow, with a confirmation). You can remove someone from your own followers.
- Going private keeps your current followers. Going public approves any pending requests.
- A private profile you don't follow shows only its header, counts, and a Follow button.

## Activity inbox

The bell on the Feed opens an inbox with a dot for anything new since you last looked:

- Follow requests, pinned at the top, with Approve and Decline
- New followers, and private accounts that accepted your request
- A friend ranked a place you've ranked (after you did), or a place on your Want to Try list
- A friend bookmarked a place you've ranked

Place activity only counts people you follow, not every public account.

Likes and comments will join it later.

## Bookmarks (Want to Try)

A bookmark button on the map card, Place screen, Feed cells, and search results saves a place
you haven't been to. Bookmarks show in My Lists under Want to Try, get their own pin badge on the
map, and post "X bookmarked Y" to the Feed. They follow the same privacy as rankings. Ranking a
place removes your bookmark of it.

## Place screen

A map header, then your score, your friends' average (with a count), and the community score.
Below that: your notes, dishes, and photos, friends who went with their scores and notes, and
friends who want to try it. A … menu has Edit and Remove from My Lists.

## Editing and Settings

- Your own rankings have a … menu with Edit and Remove from My Lists in the Feed, on your
  Profile, and on the Place screen. Edit reuses the rate flow's details sheet for notes, dishes,
  and photos. Removing a ranking always asks first.
- Edit Profile sets your photo (chosen from your library and cropped to a square), name,
  @handle, and Private Account. Your photo shows on your avatar everywhere and on the Profile tab.
- Settings has Edit Profile, Blocked Accounts, Import from Beli, the app version, Sign Out, and
  Delete Account, which asks you to type your @handle.

## Safety

- Other people's Feed items and profiles have a … menu with **Report** and **Block**. A ranking
  can be reported for its notes or photos, and a profile for the person. Reasons are spam,
  inappropriate photos, harassment, or something else. A reported ranking disappears for you,
  and you're offered to block the person.
- Blocking removes follows in both directions and hides you from each other everywhere: Feed,
  search, suggestions, profiles, the Place screen, and the inbox. They aren't told. Unblock from
  their profile or Settings → Blocked Accounts; follows don't come back.

## Restaurant data

Restaurant search and metadata come from **Apple MapKit** (`MKLocalSearch` filtered to food
points of interest). It's free, needs no API key, and is native on iOS. Our database keeps its own
`restaurants` table keyed by our own UUID and stores Apple's place identifier for de-duplication.

## Importing from Beli

Many new users will already have years of rankings in Beli, so Tummy can import them from a file.
Beli has no public API or export button, so the user brings the file:

- A CSV file in Tummy's own simple format with `name`, `address`, `category`, and `score`
  columns, plus optional `notes` and `date`. Categories can use Tummy's names or Beli's.
- People can make it with an unofficial exporter run on their own account (e.g., `beli-client`),
  from a copy of their data requested from Beli, or by hand. A short guide explains each.
- Tummy matches each row to a MapKit place near its address and shows a review screen to fix
  or skip rows it couldn't match.
- The Beli score only picks the bucket: 6.8 and up is Liked it, 3.4 to 6.7 is It was fine, and
  the rest is Didn't like it. Within a bucket, a higher Beli score ranks higher, and the score
  comes from `ScoreCurve` like any other ranking.
- Import is offered only before you've ranked anything, from My Lists' empty state and Settings.
- Friends see one "imported N places from Beli" Feed item instead of one per place.

Tummy never asks for Beli credentials or calls Beli's servers (see [decisions.md](decisions.md)).

## Out of scope for v1

- Leaderboards and curated lists of places to try (Want to Try bookmarks are in)
- Ranking dishes
- Android or web clients
- Offline mode (deferred; see [decisions.md](decisions.md))
- Comments and likes on feed items
- Push notifications (they come with the backend)
