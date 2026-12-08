# Supabase backend

Postgres with RLS, an RPC for every write, photos in Supabase Storage, and one Edge Function that
cleans up deleted photos. The design is in
[docs/architecture.md](../docs/architecture.md#backend), and the decisions are in
[docs/plans/07-backend.md](../docs/plans/07-backend.md).

```
migrations/   One file per concern: tables, visibility, scoring, accounts, rankings, inbox, feed,
              purges, and storage
seed.sql      The app's sample data. Generated; don't edit by hand.
functions/    purge, its shared code, and the Deno tests for Storage, purges, and concurrent ranks
tests/        pgTAP tests, sharing helpers/setup.psql
scripts/      The test runner, the smoke test, and the score-vector test generator
```

## Running it locally

You need Docker (Colima works), the Supabase CLI, and Deno.

```bash
supabase start
cp supabase/functions/.env.example supabase/functions/.env.local
supabase functions serve --env-file supabase/functions/.env.local
```

`supabase start` applies the migrations and the seed. Every sample user can sign in as
`<handle>@example.test` with the password `tummy-local-password`, for example
`arvonit@example.test`. Studio, Realtime, image transformations, and analytics are turned off in
`config.jsonc` to save disk space.

## Testing

`scripts/check.sh` runs everything below, plus formatting and lint. To run
pieces by hand:

```bash
supabase db reset
supabase test db
supabase/scripts/test-functions.sh
supabase/scripts/smoke.sh
```

- `supabase test db` runs the pgTAP tests. Each file clears the seed data inside its own
  transaction and rolls back.
- `test-functions.sh` runs the Deno tests for Storage uploads and reads, the purge function, and
  concurrent ranks. It needs `supabase functions serve` running. One test stops and restarts the
  Storage container to force a failed purge.
- `smoke.sh` drives two seeded users through the real API, then deletes a third account and
  waits up to 7 minutes for the cron job to purge it. It changes the seed data, so reset after.
- `01_score_vectors.test.sql` is generated from the score vectors the Swift tests use. After
  changing `app/TummyTests/Fixtures/score_vectors.json`, run
  `deno run --allow-read --allow-write supabase/scripts/score-vector-test.ts`.
- The seed is generated from `app/Tummy/SampleData`. After changing the sample data, run
  `python3 supabase/scripts/generate-seed.py`.

## RPC reference

Call these through PostgREST (`supabase.rpc(name, args)` in Swift) as a signed-in user. Each one
acts as `auth.uid()` and rejects deleted accounts with `account_deleted`. Errors come back as a
message: `invalid_position`, `invalid_handle`, `handle_taken`, `cannot_follow`, `cannot_block`,
`invalid_report`, `invalid_photos`, `account_has_rankings`, `invalid_positions`, or `not_found`.

### Rankings and bookmarks

| RPC | Arguments | Returns |
| --- | --- | --- |
| `rank` | `apple_place_id, name, cuisine, neighborhood, latitude, longitude, category, bucket, at_position, notes?, dishes?` | the `rankings` row |
| `update_details` | `ranking_id, notes, dishes, photos` (`[{id, width, height}]`, the full list in order, at most 10) | nothing |
| `import_rankings` | `rankings`: a JSON array of `rank`'s place fields plus `category, bucket, position, notes?, ranked_at?` | the count |
| `delete_ranking` | `ranking_id` | nothing |
| `add_bookmark` | `apple_place_id, name, cuisine, neighborhood, latitude, longitude, category` | the `bookmarks` row |
| `remove_bookmark` | `bookmark_id` | nothing |

`at_position` counts from 0, the worst place in the list, up to the list's size. Re-ranking a
place keeps its ID and `ranked_at`, and ranking a place removes your bookmark of it. To add
photos to a new ranking, call `rank`, upload to Storage (below), then call `update_details`.

### People

| RPC | Arguments | Returns |
| --- | --- | --- |
| `follow` | `user_id` | `accepted`, or `pending` for a private account |
| `unfollow`, `approve_request`, `decline_request`, `remove_follower`, `block`, `unblock` | `user_id` | nothing |
| `update_profile` | `name, handle, is_private, has_avatar` | nothing |
| `my_profile` | none | your profile, including `activity_seen_at` |
| `mark_activity_seen` | none | nothing |
| `report` | `reason`, and `ranking_id` or `user_id` | nothing |
| `register_device` | `token` | nothing |
| `delete_account` | none | nothing. The account is hidden at once and purged within minutes. |

For `update_profile`, upload the avatar to Storage first, then pass `has_avatar: true`.
Passing `false` removes it.

### Reads

| RPC | Arguments | Returns |
| --- | --- | --- |
| `feed_page` | `before_at?, before_id?, page_size?` (default 30, at most 100) | rows with `kind` (`ranking`, `bookmark`, or `import`), `id`, `sort_at`, the user, the restaurant, `category`, `bucket`, `score`, `is_re_ranked`, `notes`, `dishes`, `photo_ids`, and `import_count` |
| `inbox_page` | `before_at?, before_id?, page_size?` | rows with `kind`, `created_at`, the actor, the ranking or bookmark and restaurant, `score`, and for `ranked_your_place` your `my_ranking_id`, `my_bucket`, and `my_score` |
| `pending_requests` | none | people asking to follow you, newest first |
| `has_unread_activity` | none | whether anything arrived since `mark_activity_seen` |
| `upload_allowance` | none | `photos_left` in the past 24 hours and `storage_full`, for the UI. The upload policies enforce the same limits. |
| `place_scores` | `apple_place_id` | `my_score`, `friends_score` and `friends_count`, and `community_score` (null until 3 people have ranked it) |

For the next page, pass the last row's `sort_at` (or `created_at`) and `id`. Tables are also
readable directly under RLS, for profiles, follows, rankings, and bookmarks.

## Photos

Two private Storage buckets take JPEGs up to 1 MB:

| Bucket | Path | Who can upload | Who can read |
| --- | --- | --- | --- |
| `ranking-photos` | `<ranking_id>/<photo_id>.jpg` and `<ranking_id>/<photo_id>-thumb.jpg` | the ranking's owner | anyone who can see the ranking |
| `avatars` | `<user_id>.jpg` | that user, who can replace it | anyone who can see the profile |

The app uploads with the Storage SDK, and reads by signing URLs in batches with
`createSignedUrls(paths, 3600)`, one call per Feed page. The policies reuse the ranking and
profile rules, so blocked, private, and deleted accounts' photos stay hidden.

Uploads stop before the Free plan's 1 GB, which would restrict the whole project:

- Every upload stops once both buckets hold 800 MB.
- Ranking photos stop after 60 files (30 photos and their thumbnails) per person in any 24 hours.
  Avatars don't count toward this.

Only the purge function deletes files. A daily cron job queues purges for photo files older than a
day that were never attached with `update_details`.

## The purge function

`purge` is for `pg_cron` only. Every 5 minutes, when jobs are due, the cron job calls it with the
URL and secret in Vault, and it checks the `x-purge-secret` header. It deletes files through the
Storage API, and for account jobs then deletes the auth user. Its only setting is `PURGE_SECRET`,
which `scripts/deploy.sh` replaces on every deploy.

## Backups

There are none for the MVP. To take one by hand, with the session pooler URL from the Supabase
dashboard:

```bash
supabase db dump --db-url "$SUPABASE_DB_URL" -f tmp/backup.sql
supabase db dump --db-url "$SUPABASE_DB_URL" --data-only -f tmp/backup-data.sql
```
