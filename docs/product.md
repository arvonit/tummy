# Product

## Core loop

1. A user visits a place and opens the rate flow.
2. They pick its category (see below) and a bucket: **Liked it**, **It was fine**, or
   **Didn't like it**, and can add the visit's notes, dishes, photos, and date on the same sheet.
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

Each user has exactly one ranked entry per place. Dishes are free-text tags on a visit, not ranked
items. Ranking dishes is a possible future feature.

A ranked entry can have many **visits**. A visit has:

- Visit date (defaults to today)
- Notes (optional free text)
- Dish tags (optional)
- Up to 5 photos (optional)

Revisiting a place adds a visit and lets the user re-rank the existing entry. It never creates a
duplicate ranking.

## Navigation

A `UITabBarController` with three tabs plus a round + set apart at the trailing end. Tabs show
icons only (their names stay as VoiceOver labels), and Profile shows your avatar:

| Tab | Contents |
| --- | --- |
| **Home** | The Feed: recent rankings, visits, and bookmarks from people you follow, newest first, with "Tummy" centered in the bar. Your own items read "You ranked…". A bell opens the activity inbox |
| **My Lists** | Been (your ranked places with scores) and Want to Try (your bookmarks). Scrolling chips filter by category (All merges every list, sorted by score) |
| **Profile** | Your stats, score distribution, followers, Been and Want to Try, and a gear for Settings |
| **+ (Add)** | An iOS 26 search tab: tapping it turns the tab bar into the system search field. A Places / People switch floats at the top. **Places** is a full-screen map with clustered pins and a panel above the field: category chips, Recents, and Suggested Places, then "Search Nearby", ranked matches, and Apple places as you type. Picking a result or pin shows a card for opening, ranking, or bookmarking it. **People** shows Suggested for You cards and Recent people, then matching people as you type |

**Rating** is a modal flow, not a tab. It starts from a restaurant (map pin, search result, or
detail page) or from a Feed item. A `+` button in Feed and My Lists, which needs a place picker,
is deferred.

## Social model

- Beli-style: accounts are **public by default** and follows are one-way.
- A user can make their account **private**. Follows of a private account become requests that
  need approval, and only approved followers see that user's list, visits, and photos.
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

Likes and comments will join it later.

## Bookmarks (Want to Try)

A bookmark button on the map card, Place screen, Feed cells, and search results saves a place
you haven't been to. Bookmarks show in My Lists under Want to Try, get their own pin badge on the
map, and post "X bookmarked Y" to the Feed. They follow the same privacy as rankings. Ranking a
place removes your bookmark of it.

## Place screen

A map header, then your score, your friends' average (with a count), and the community score.
Below that: your visits (each can be edited or deleted), friends who went with their scores and
latest notes, and friends who want to try it.

## Editing and Settings

- Your own visits have a … menu with Edit and Delete in the Feed, on your Profile, and on the
  Place screen. Edit reuses the rate flow's details sheet for notes, dishes, photos, and date.
- Deleting your only visit to a place offers to remove the place from your lists instead, so a
  ranking always has a visit. Removing a ranking always asks first.
- Settings has Edit Profile (name, @handle, and Private Account), the app version, Sign Out, and
  Delete Account, which asks you to type your @handle.

## Restaurant data

Restaurant search and metadata come from **Apple MapKit** (`MKLocalSearch` filtered to food
points of interest). It's free, needs no API key, and is native on iOS. Our database keeps its own
`restaurants` table keyed by our own UUID and stores Apple's place identifier for de-duplication.

## Importing from Beli

Many new users will already have years of rankings in Beli, so Tummy can import them from a file.
Beli has no public API or export button, so the user brings the file:

- A CSV or JSON file in Tummy's own simple format: name, address, category, Beli score, notes,
  and visit dates, listed in ranked order within each category.
- People can make it with an unofficial exporter run on their own account (e.g., `beli-client`),
  from a copy of their data requested from Beli, or by hand. A short guide explains each.
- Tummy matches each row to a MapKit place and shows a review screen for rows it can't match.
- The Beli score only picks the bucket. Within a bucket, Beli's order becomes the rank, and the
  score comes from `ScoreCurve` like any other ranking. The bucket cutoffs are decided in the
  import's plan.
- Importing a place you've already ranked adds its visits and keeps your Tummy ranking.

Tummy never asks for Beli credentials or calls Beli's servers (see [decisions.md](decisions.md)).

## Out of scope for v1

- Leaderboards and curated lists of places to try (Want to Try bookmarks are in)
- Ranking dishes
- Android or web clients
- Offline mode (deferred; see [decisions.md](decisions.md))
- Comments and likes on feed items
