# Plan 07: Supabase backend

> **Status: in progress** on `feature/backend`, branched from `feature/mvp-polish` after plan 06
> was committed there. Everything is built and passes locally. Photos moved from R2 to Supabase
> Storage (decision 47), so steps 4 and 7 changed. The first deploy waits for the user's Supabase
> project. Decisions made along the way are in the decision matrix below.

## Context

Plans 01–06 built the whole app on in-memory sample stores. Step 7 in `docs/README.md` is the
backend. After a grill-me pass and a look at a GCP fan-out design, the user chose the simplest
path to an MVP:
- **Supabase only.** Auth, Postgres with RLS, SQL RPCs for every write, and two Edge Functions.
- **The Feed is a plain SQL query at read time.** Nothing is fanned out.
- **The activity inbox is written by triggers.**
- **Photos are in Supabase Storage for now** (decision 47), with upload limits that keep the
  project under the Free plan. They were on Cloudflare R2 until the user chose not to risk charges.
- **No GCP and no Rust service.** `services/` stays reserved for phase 2.

No app code changes. The only iOS addition is a shared score-vector fixture and its test. Plan 08
moves the app's stores onto these RPCs and adds Sign in with Apple, photo uploads, device
registration, and push.

**Done when:**
- `supabase start` brings up the schema, RLS, RPCs, triggers, cron jobs, and seed data (the app's
  sample users and data). `supabase test db` passes.
- Every store method in `app/Tummy/Stores/*Store.swift` has an RPC with the same rules.
  `feed_page`, `inbox_page`, and `place_scores` return live scores that honor `can_see`, follows,
  and reports.
- Storage uploads and reads, and the `purge` Edge Function, pass their Deno tests. A deleted
  account or ranking has its files removed, with retries, and uploads stop at the limits.
- The same score vectors pass in Swift and SQL.
- `scripts/check.sh` runs every check locally, and `scripts/deploy.sh` deploys from the user's
  Mac after one confirmation. There's no CI/CD (decision 46).
- Docs and `decisions.md` match.

## Decision matrix

| # | Decision | Options considered | Chosen | Why | From |
| --- | --- | --- | --- | --- | --- |
| 1 | Backend shape | GCP Rust fan-out service; Rust read API on Cloud Run; Supabase only | Supabase only, with the Feed as a SQL query at read time | Easiest MVP. The Feed can't drift from source tables. Timelines can come later behind the same RPC | Grill-me |
| 2 | Feed | Stored timelines; SQL at read time | `feed_page(cursor, limit)`, run as the caller under RLS. It unions rankings, bookmarks, and one import summary per person, for you and accepted follows, drops reported rankings, scores with `score_curve`, and pages 30 at a time by keyset on `(sort_at, id)`. It returns photo IDs | Milliseconds at friends scale with the feed indexes | Grill-me |
| 3 | Inbox | Derived query; rows written by triggers | `inbox_items` rows written by triggers in the same transaction. Place activity only from people you follow. Follow activity always. Pending requests are read live | Cheap reads and unread checks. Pushes hang off these rows in plan 08 | Grill-me |
| 4 | Visibility | — | One `can_see(viewer, owner)` (`SECURITY DEFINER STABLE`) behind every RLS policy. Only the blocker reads a block row. Deleted accounts are invisible | One rule, mirroring `AppContext.canSee`. The blocked person isn't told | Grill-me, review |
| 5 | Scores | Stored column; computed in SQL | An `IMMUTABLE` SQL port of `ScoreCurve` with shared test vectors. Never stored. Bucket size counts every ranking in it | Pages and averages need server-side scores | Grill-me, review |
| 6 | Community score | Public only; everyone; everyone with a minimum | Every non-deleted ranking, shown only once 3 or more people have ranked the place | Better data without revealing one private person's score | Grill-me |
| 7 | Writes | Direct table writes under RLS; all RPCs | Every mutation is an RPC using `auth.uid()`, with no client write grants. `rank` takes a per-user advisory lock, validates the position, and updates re-ranks in place. Deleted callers are rejected | Invariants live on the server, and it's safe under concurrency | Grill-me, review |
| 8 | Idempotency keys | Request IDs on non-idempotent RPCs; none | Not now | Duplicate re-ranks are rare and fixable | Grill-me |
| 9 | Accounts | App-created profile; signup trigger | A trigger on `auth.users` creates the profile with handle `user_<12 hex of the UID>`. `delete_account` sets `deleted_at` (hidden at once) and queues a purge | No orphans | Grill-me |
| 10 | R2 cleanup | Synchronous function; purge queue | **Updated by decision 47.** `private.purge_jobs` rows are queued when an account, ranking, or photo goes away. `pg_cron` calls the `purge` Edge Function through pg_net every 5 minutes. It deletes R2 objects, then the auth user for account jobs (cascading every row), and failures retry with backoff | One retrying path for every R2 deletion | Grill-me |
| 11 | Photo URLs | Rust signs; Edge Function | **Reversed by decision 47.** The `photo-urls` Edge Function issues presigned PUTs for your own ranking and avatar keys, and signs GETs in batches (one call per Feed page). It reads `ranking_photos` with your JWT, so RLS decides | Keeps decision 30 with no service in between | Grill-me |
| 12 | Push | Build now; seam only | Only a `device_tokens` table. The sender comes in plan 08 | Can't test without device registration | Grill-me |
| 13 | Backups | GCS; R2; Actions artifacts; none | None for now. A `supabase db dump` command is documented | Accepted risk for the MVP | Grill-me |
| 14 | Environments | — | **Reversed by decision 47.** Local Supabase (Docker) plus one Supabase Free project. Floci stands in for R2 locally | Cheapest | Grill-me |
| 15 | Local photo storage | MinIO; dev R2 bucket; SeaweedFS; Supabase S3; Floci; LocalStack | **Reversed by decision 47.** Floci, an MIT-licensed S3 emulator, in Docker for local work and CI. SeaweedFS is the fallback if the spike fails | MinIO was archived. Fully offline, with no account or token | Grill-me |
| 16 | R2 infrastructure | Dashboard; Terraform | **Reversed by decision 47.** Terraform in `infra/` with the Cloudflare provider: the private `tummy-photos` bucket, CORS for presigned PUTs, `prevent_destroy`, and an object-read-and-write token limited to that bucket | Reproducible, and rotation is one apply | Grill-me |
| 17 | Terraform state | R2 backend; HCP; local | **Reversed by decision 47.** The S3 backend pointed at a private `tummy-tfstate` R2 bucket, created once by hand. One deploy at a time. Try the S3 lockfile in a spike | Free and private, so it can hold the token secret | Grill-me |
| 18 | Token ownership | User-owned; account-owned | **Reversed by decision 47.** Account-owned tokens, falling back to user-owned if the provider spike fails | Not tied to a personal login | Grill-me |
| 19 | Generated secrets | — | **Reversed by decision 47.** Terraform's `random_password` generates the purge secret, which flows to Supabase function secrets and Vault | No hand-handled secrets | Planning |
| 20 | Who applies Terraform | Manual; deploy workflow | **Updated by decision 46.** The deploy workflow. The Cloudflare deploy token lives only in the `production` environment's secrets | One deploy path | Grill-me |
| 21 | Plan review | Apply blindly; plan on PRs; second approval when changed | **Updated by decision 46.** After the first approval, `terraform plan -detailed-exitcode` runs. A second approval, in the `production-infra` environment, is required only when R2 changes | You see infrastructure changes without an extra click on routine deploys | Grill-me |
| 22 | Deploy | Manual CLI; GitHub with one approval | **Updated by decision 46.** CI on every push. On merge to `main`, after approval: Terraform → `supabase secrets set` → `db push` → Vault secrets → `functions deploy` | One gate. Secrets exist before code reads them | Grill-me |
| 23 | Migrations | — | Expand-only (old functions serve until the last step). Rollback means a new migration | Safe ordering | Planning |
| 24 | Postgres version | — | `db.major_version` in `supabase/config.jsonc` (CLI 3.x replaced `config.toml`) pinned to the cloud project's: 17 | Local and cloud behave the same, including `erfc` | Review |
| 25 | iOS scope | Thin slice; all stores; backend only | Backend only. RPC result shapes are documented in `supabase/README.md` and pinned by pgTAP | Reviewable. Plan 06 stays separate | Grill-me |
| 26 | Branch | — | Commit plan 06 on `feature/mvp-polish`, then `feature/backend` | Clean history. The schema needs plan 06's model | Grill-me |
| 27 | Scale | — | Designed for a friends TestFlight (about 100 users). Fan-out, timeline caps, and inactive-user skipping were researched and deferred | Not needed at this scale | Research |
| 28 | Local services | Full stack; trimmed | **Updated by decision 47.** Studio, Realtime, Storage, the mail catcher, and analytics are off in `config.jsonc`. The experimental CLI stack isn't used | The plan doesn't use them, and they save several GB of disk | Building |
| 29 | S3 region | Hard-coded `auto`; setting | **Reversed by decision 47.** `S3_REGION` is `us-east-1` for Floci and `auto` for R2 | Floci rejects `auto` | Building (spike) |
| 30 | Floci auth | — | **Reversed by decision 47.** Floci serves unsigned GETs, so bucket privacy is checked only on real R2. Deno tests check the functions' own refusals | Emulator limit | Building (spike) |
| 31 | Local cron target | `host.docker.internal`; Docker network name | `http://host.docker.internal:54321/functions/v1/...` in Vault, with `supabase functions serve` running. Both work under Colima | Same shape as the cloud URL | Building (spike) |
| 32 | Spike order | Cloudflare first; schema first | The Floci and Supabase spikes ran first. The Cloudflare spike waits for step 7, since only Terraform depends on it. Its files are in `tmp/spikes/cloudflare/` | The user chose to come back to it at Terraform | User |
| 33 | Profile columns | Draft `username` and `display_name`; the app's names | `name` and `handle`, as in `User`. `avatar_updated_at` replaces a stored avatar key. Columns other people shouldn't read come from `my_profile()` | One vocabulary from Swift to SQL | Building |
| 34 | Photo keys | Stored key columns; derived | Derived from IDs: `rankings/<ranking>/<photo>.jpg`, `-thumb.jpg`, and `avatars/<user>.jpg` | Nothing to keep in sync | Building |
| 35 | Attaching photos | `rank` takes photos; `update_details` only | `rank` takes notes and dishes. Photos attach through `update_details` after uploading, since the key needs the ranking ID | A new ranking has no ID until `rank` returns | Building |
| 36 | Server limits | None; generous | Notes 2,000 characters, 20 dishes, 10 photos, names 50, imports 2,000 rankings, and pages 100 rows | The app has no limits yet, and the server shouldn't accept anything | Building |
| 37 | Purge queue access | Direct Postgres from the function; RPC wrappers | `purge_claim`, `purge_complete`, and `purge_fail` in `public`, granted only to `service_role`, wrapping the `private` functions | No database driver in the function | Building |
| 38 | Default privileges | Schema-level revoke; global revoke | A global `alter default privileges revoke execute on functions from public`, plus explicit grants | pgTAP showed the schema-level revoke left PUBLIC able to call every function | Building (test) |
| 39 | JWT check in functions | `getClaims`; `getUser` | **No longer used: no function takes a user JWT after decision 47.** `auth.getUser(token)` | `getClaims` couldn't fetch the local signing keys through the gateway. One local call per request is fine | Building |
| 40 | Presigned URL host | One endpoint; separate public endpoint | **Reversed by decision 47.** `S3_PUBLIC_ENDPOINT` names the host in presigned URLs, so locally the function reaches Floci at `host.docker.internal` while clients use `127.0.0.1`. On R2 both are the same | Docker networking | Building |
| 41 | Avatar reads | Public avatars; signed | **Reversed by decision 47.** `photo-urls` also signs avatar GETs for profiles RLS shows you | Keeps blocked people's avatars hidden like everything else | Building |
| 42 | Concurrency test | pgTAP; Deno | Concurrent first ranks are a Deno test with parallel API calls. pgTAP covers everything else | pgTAP runs in one connection | Building |
| 43 | Batch delete checksum | Web Crypto; `node:crypto` | **Reversed by decision 47.** `Content-MD5` from `node:crypto` | Deno's Web Crypto has no MD5, which the spike missed | Building |
| 44 | Local secrets | Hand-set; seeded | The seed puts the local purge URL and secret in Vault, and every sample user gets the local password `tummy-local-password` | Cron and the smoke test work right after `supabase db reset`. The seed never runs in the cloud | Building |
| 45 | Deploy shape | Three jobs; plan job deploys | **Updated by decision 46.** The `plan` job (in `production`) deploys Supabase itself when R2 is unchanged. Otherwise `apply` (in `production-infra`) re-plans under the lock, applies, and deploys. Both use one composite action, and both environments hold the same secrets | Exactly one approval on routine deploys. A saved plan file would hold secrets, so it isn't passed between jobs | Building |
| 46 | CI/CD | GitHub Actions CI and deploy; local scripts | **Updated by decision 58.** No CI/CD. `scripts/check.sh` runs format, lint, the score-vector sync, pgTAP, the function tests, and Terraform's checks. `scripts/deploy.sh` runs them, plans Terraform and applies only on a yes, then after a second yes sets function secrets, pushes migrations, writes Vault, and deploys functions. Secrets live in the gitignored `infra/.env` | The user expects a full Supabase stack per push to burn through the GitHub Actions minutes. Deploys happen when the user chooses | User |
| 47 | Photo storage | Cloudflare R2; Supabase Storage | Supabase Storage for now. R2 returns if the app grows to hundreds of users | R2 needs a card and has no spending cap. The Free plan can't bill | User |
| 48 | Staying under the Free plan | Let Supabase enforce it; our own cap; cap plus per-person limit | Uploads stop at 800 MB in total, and at 30 photos (60 files) per person in any 24 hours | Going over 1 GB restricts the whole project, not just Storage | Grill-me |
| 49 | Where limits are enforced | Upload policy; reservation RPC; signing function | The Storage insert policies call `can_upload(bucket)`, a `security definer` function that sums stored bytes and counts the caller's recent files | No extra request, and it counts real stored sizes. It can overshoot by at most one file | Grill-me |
| 50 | Buckets | One; two; three | `ranking-photos` (`<ranking>/<photo>.jpg` and `-thumb.jpg`) and `avatars` (`<user>.jpg`), both private | One simple path rule and policy each | Grill-me |
| 51 | File size | 512 KB; 1 MB; 2 MB | JPEGs up to 1 MB, set on both buckets | About 3x a downscaled photo, and one bad upload can't take much of the cap | Grill-me |
| 52 | Reads | Signed URLs for 1 hour or 15 minutes; authenticated downloads | Signed URLs for 1 hour, signed in batches with `createSignedUrls`. The read policies reuse ranking and profile visibility | One call per Feed page, and the image cache keys on the path | Grill-me |
| 53 | Deletes | Purge queue; app deletes; immediate call | The purge queue stays, deleting through the Storage API with the service role | Supabase blocks deleting `storage.objects` rows from SQL, and the queue retries | Grill-me |
| 54 | Unattached uploads | Daily sweep; leave them; hourly sweep | A daily cron job queues purges for photo files older than a day with no `ranking_photos` row | Orphans would count against the cap | Grill-me |
| 55 | What the limits count | Both everything; avatars exempt; split | The 800 MB cap counts both buckets. The daily limit counts only ranking photos | A new avatar replaces the old one, so it barely grows storage | Grill-me |
| 56 | Checking limits first | `upload_allowance()`; handle the error | `upload_allowance()` returns photos left in the past 24 hours and whether storage is full, for the UI | Plan 08 can disable adding photos instead of failing halfway | Grill-me |
| 57 | Terraform and `infra/` | Remove it; keep it unused; keep a stored secret | `infra/` stays on disk, gitignored, for a future R2 move or a fan-out experiment. `deploy.sh` doesn't call it | The user may build the fan-out service and R2 as a toy, and expects R2 at scale | User |
| 58 | Deploy without Terraform | Stored purge secret; fresh each deploy | `deploy.sh` reads `supabase/.env.deploy`, asks once, makes a fresh purge secret, sets it in function secrets and Vault, pushes migrations, and deploys `purge` | Nobody handles the secret, and both places always match | Building |
| 59 | Policy column names | — | Storage policies say `objects.name`, because inside a `profiles` subquery `name` means the display name | Tests caught avatars being unreadable | Building (test) |
| 60 | Deleted uploaders | Check in the policy; in `can_upload` | `can_upload` checks the caller isn't deleted | Policies run as the user, who can't read `profiles.deleted_at` | Building (test) |

## How the code should be written

- **SQL:**
  - One migration per concern, named by timestamp.
  - Security definer only where needed, with `SET search_path = ''` and fully qualified names.
  - Policies wrap the user as `(select auth.uid())`.
  - `REVOKE EXECUTE ... FROM PUBLIC` on the `private` schema and on internal functions
    (including default privileges), then grant explicitly.
- **Edge Functions:**
  - Deno and TypeScript, small, with no framework.
  - Verify the JWT and require `role = authenticated`.
  - Storage access goes through supabase-js with the service role.
- Follow the user's global rules: lines up to 100 characters, uppercase acronyms, no banner
  comments, fish-compatible commands in READMEs, and `tmp/` for scratch work.
- Ask before installing `supabase` and `terraform` via Homebrew. Don't commit beyond step 0
  until the user says so.

## Steps

### 0. Branch
Commit plan 06's work on `feature/mvp-polish`, create `feature/backend`, and write this plan to
`docs/plans/07-backend.md`.

### 1. Spikes (stop and report if any fail)
- **Floci:**
  - A presigned PUT, then GET, from the Edge Function's signing library works.
  - The CORS preflight works.
  - Deleting by prefix works.
  - If any fails, switch to SeaweedFS and tell the user.
- **Cloudflare provider:**
  - an account-owned token scoped to one bucket
  - the R2 S3 credentials derived from it (access key = token ID, secret = SHA-256 of the
    value)
  - bucket CORS
  - the R2 state backend, plus the S3 lockfile
- **Supabase:**
  - The trigger on `auth.users` applies through `db push`.
  - `pg_cron`, pg_net, and Vault reach a local Edge Function through `host.docker.internal`.
  - `erfc` exists on the pinned version.

### 2. Schema — `supabase/migrations/`
- **Tables:**
  - Enums: `place_category`, `bucket`, `follow_status`, `report_reason`, and `inbox_kind`.
  - Tables as reviewed with the user: `profiles` (with `deleted_at`), `follows`, `blocks`,
    `restaurants`, `rankings` (a deferrable dense-position unique), `ranking_photos`,
    `bookmarks`, `reports` (exactly one target), `inbox_items` (FKs cascade from the ranking or
    bookmark, unique `NULLS NOT DISTINCT`), `device_tokens`, and `private.purge_jobs`.
  - Indexes `rankings (user_id, updated_at desc, id desc)`,
    `bookmarks (user_id, created_at desc, id desc)`, and
    `inbox_items (recipient_id, created_at desc, id desc)`.
- **`can_see` and RLS:**
  - Owned rows are readable when `can_see` is true.
  - Reports, device tokens, and inbox items are visible only to their owner or recipient.
    Blocks are visible only to the blocker. Restaurants are readable by every signed-in user.
  - No client insert, update, or delete grants.
- **Scoring:**
  - `score_curve(position, count, bucket)`, ported from
    `app/Tummy/Scoring/ScoreCurve.swift`.
  - `community_score(restaurant_id)`.
  - `place_scores(apple_place_id)`: yours, friends' average and count, and community.
- **RPCs** mirroring each store:
  - `RankingStore`:
    - `rank`: lock per user, upsert the restaurant, close the old gap, shift, and update or
      insert. Remove the caller's bookmark of the place.
    - `update_details`: notes, dishes, and photo rows, with no `updated_at` bump. Removed
      photos queue purges.
    - `import_rankings`: empty accounts only, positions contiguous from 0.
    - `delete_ranking`: queues a purge of the ranking's prefix.
  - `BookmarkStore`: `add_bookmark` and `remove_bookmark`.
  - `UserStore`:
    - `follow`, `unfollow`, `approve_request`, `decline_request`, `remove_follower`, `block`,
      and `unblock`, with the rules of `SampleUserStore`.
    - `update_profile`: handle rules from `User.isValidHandle`, case-insensitive uniqueness,
      and going public approves pending requests.
    - `mark_activity_seen`.
  - `ModerationStore`: `report`.
  - `AuthStore`: `delete_account`.
  - Plan 08's seam: `register_device`.
- **Reads:**
  - `feed_page(cursor, limit)` (decision 2).
  - `inbox_page(cursor, limit)`: rows joined to live rankings and bookmarks, filtered by
    `can_see`, with your matching ranking for "ranked your place".
  - `pending_requests()`.
- **Inbox triggers**, per `app/Tummy/Models/ActivityItem.swift`, limited to recipients who
  follow the actor:
  - A first, non-imported ranking writes `ranked_your_place` when you ranked the place
    earlier, otherwise `ranked_your_bookmark` when you bookmarked it earlier.
  - A bookmark writes `bookmarked_your_place` when you've ranked it.
  - An accepted follow writes `new_follower`, plus `accepted_request` when `accepted_at` is set.
  - Deleting a follow removes the pair's follow-kind rows. Ranking and bookmark rows cascade.
- **Purges:**
  - `delete_account` queues one job with every ranking prefix, the avatar key, and the user ID.
  - Per-ranking and per-photo triggers skip owners with `deleted_at` set.
  - `private.claim_purges(limit)` leases due jobs. `pg_cron` runs every 5 minutes, and calls
    pg_net with the URL and secret from Vault only when jobs are due and the secrets exist.
- **Signup trigger** (decision 9).

### 3. Seed — `supabase/seed.sql`
- Insert the sample users from `app/Tummy/SampleData/sample_users.json` into `auth.users`. The
  trigger makes their profiles, which the seed then `UPDATE`s with names and handles.
- Insert the follows, restaurants, rankings (preserving positions and dates), and bookmarks from
  `sample_rankings.json` and `sample_bookmarks.json`. The triggers build the inbox.
- Write the seed from a small script in `tmp/`, so it isn't hand-copied.

### 4. Storage and the purge function (decisions 47–56)
- `20261203200900_storage.sql`: the `ranking-photos` and `avatars` buckets, their upload and read
  policies, `can_upload` and `upload_allowance`, and the daily orphan sweep.
- **`purge`** checks the purge secret, claims due jobs with the service role, deletes the files and
  folders through the Storage API, and for account jobs deletes the auth user via the Admin API.
  It records errors and backoff on failure.
- `.env.local` (gitignored) holds the local purge secret. The deploy sets a fresh one.
- Deno tests use the real Storage API: uploads, refusals, visibility, avatars, the daily limit,
  purges, and retries. pgTAP covers the 800 MB cap and the sweep with faked files.

### 5. Shared score vectors
- `app/TummyTests/Fixtures/score_vectors.json`, generated once from Swift for counts 1–60. The
  test target is a synchronized folder, so no project edits are needed.
- `app/TummyTests/ScoreVectorTests.swift` checks Swift. A pgTAP test checks `score_curve`. Both
  are within 1e-9.

### 6. pgTAP tests — `supabase/tests/`
Claims are set with `set_config('request.jwt.claims', …)` to act as seeded users. The tests
cover:
- `can_see` for private, blocked, and deleted accounts, and RLS on every table
- that clients can't write tables, and an authenticated user can't call `private` functions
- every RPC, mirroring `RankingStoreTests` and `UserStoreTests`, including concurrent first
  ranks and a re-rank keeping `id` and `ranked_at`
- `feed_page`: ordering, re-ranks, the import summary, bookmarks, hidden unfollowed, blocked,
  private, deleted, and reported items, and cursor paging
- inbox triggers and cleanup, and `place_scores` with the minimum of 3
- purge queueing, and the score vectors

### 7. Terraform — set aside (decision 57)
The Terraform for R2 is written and validates, but it's kept in a gitignored `infra/` for later.
The Cloudflare spike never ran.

### 8. Checks and deploy — `scripts/` (decision 46)
- **`check.sh`**: `deno fmt --check` and `deno lint`, the score-vector test matching its fixture,
  `supabase start`, `supabase test db`, and the Deno tests with the functions served.
- **`deploy.sh`**, reading `supabase/.env.deploy` (decision 58):
  1. `check.sh`, unless `--skip-checks`.
  2. Lists pending migrations and asks before changing anything.
  3. Makes a fresh purge secret, then runs `supabase secrets set`, `supabase db push` (pooler
     URL), the Vault secrets via `psql`, and `supabase functions deploy`.

### 9. Docs
- `docs/plans/07-backend.md`: this plan.
- `docs/README.md`: step 7 links plan 07, and step 8 is plan 08 (the iOS switch).
- `architecture.md`:
  - the Backend section (Supabase only, RPCs, the inbox triggers, the purge queue, and photos in
    Storage with their limits)
  - the data model as built
  - the repo layout's `scripts/`
- `decisions.md`: new rows for decisions 1, 3, 5, 7, 10, 13, and 16. Mark #12 (backend v1 is
  Supabase direct) as confirmed, and #30 as updated by decision 11.
- `product.md`: place activity in the inbox counts only people you follow.
- `rating-system.md`: scores are computed in SQL from the same curve, never stored, and the
  whole bucket counts.
- `CLAUDE.md`: the layout (`scripts/`) and backend check and deploy commands.
- `supabase/README.md` (local setup, RPC reference, and the manual dump command) and
  the Storage limits.

## Verification
- `supabase db reset && supabase test db`: everything passes.
- `supabase/scripts/test-functions.sh`, with the functions served: everything passes.
- CLAUDE.md's `xcodebuild test` command: `ScoreVectorTests` passes with the rest.
- Manual local run (`supabase/scripts/smoke.sh`, using two seeded users' JWTs):
  1. Rank, re-rank, and delete through RPCs, and watch `feed_page` and `inbox_page` change.
  2. Upload a photo to Storage and fetch it with another user's signed URL.
  3. Block and unblock, and go private.
  4. Delete an account: it vanishes at once, and after the cron run its objects are gone from
     Storage and its rows from Postgres.
- First deploy, with the user:
  1. the Supabase project, `supabase/.env.deploy`, and a `scripts/deploy.sh` run
  2. `smoke.sh` against the cloud project with test accounts

## Out of scope
iOS store changes, Sign in with Apple UI, photo upload UI, push sending (plan 08), backups,
idempotency keys, any GCP or Rust service, stored timelines, likes and comments, and offline
caching.
