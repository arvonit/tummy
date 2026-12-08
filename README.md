# Tummy

Tummy is an iOS social media app for ranking restaurants, bars, bakeries, cafes, and dessert spots
with friends. You rank places by answering a few "Which did you like more?" comparisons and each
score comes from its rank on a bell curve, so most places land around 7.5-8.5 and a 10 is genuinely
rare. Unlike Beli, which spreads scores evenly, a high score means something, and Tummy is a native
Swift app, so searching for and ranking restaurants is quick and smooth.

<p align="center">
  <img src="docs/screenshots/feed.png" width="24%" alt="The Feed">
  <img src="docs/screenshots/lists.png" width="24%" alt="My Lists">
  <img src="docs/screenshots/place.png" width="24%" alt="A place">
  <img src="docs/screenshots/add.png" width="24%" alt="Adding a place from the map">
</p>

## Overview

The iOS app lives in [`app/`](app/Tummy). It's a UIKit shell with SwiftUI cells and screens, and
it gets data through store protocols, so the in-memory sample stores it runs on today can be swapped
for the backend without touching the UI. To run it, open `app/Tummy.xcodeproj` in Xcode and press
⌘R.

The backend in [`supabase/`](supabase/README.md) is Supabase: Postgres with row-level security, an
RPC for every write, the Feed as a SQL query, and photos in Supabase Storage. Locally it needs
Docker, the Supabase CLI, and Deno. `supabase start` brings it up with the app's sample data,
`scripts/check.sh` runs every test, and `scripts/deploy.sh` deploys it.

The design docs and build plans are in [`docs/`](docs/README.md).
