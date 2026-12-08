-- Tables mirroring app/Tummy/Models. Positions in a user's category and bucket are dense from 0
-- (0 = worst), checked at commit so a re-rank can shift a whole list in one transaction.
create table public.profiles (
  id uuid primary key references auth.users on delete cascade,
  name text not null default '' check (char_length(name) <= 50),
  handle text not null check (handle ~ '^[A-Za-z0-9_.]{3,20}$'),
  is_private boolean not null default false,
  -- Set when the avatar at avatars/<id>.jpg changes, so clients can refetch it. Null shows
  -- initials
  avatar_updated_at timestamptz,
  activity_seen_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  -- Set by delete_account. The row is hidden at once and removed when the purge finishes.
  deleted_at timestamptz
);
create unique index profiles_handle_key on public.profiles (lower(handle));

create table public.follows (
  follower_id uuid not null references public.profiles on delete cascade,
  followee_id uuid not null references public.profiles on delete cascade,
  status public.follow_status not null,
  created_at timestamptz not null default now(),
  -- Set only when a request is approved
  accepted_at timestamptz,
  primary key (follower_id, followee_id),
  check (follower_id <> followee_id)
);
create index follows_followee_idx on public.follows (followee_id, status);

create table public.blocks (
  blocker_id uuid not null references public.profiles on delete cascade,
  blocked_id uuid not null references public.profiles on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  check (blocker_id <> blocked_id)
);
create index blocks_blocked_idx on public.blocks (blocked_id);

create table public.restaurants (
  id uuid primary key default gen_random_uuid(),
  apple_place_id text not null unique,
  name text not null check (char_length(name) between 1 and 200),
  cuisine text check (char_length(cuisine) <= 100),
  neighborhood text not null default '' check (char_length(neighborhood) <= 100),
  latitude double precision not null check (latitude between -90 and 90),
  longitude double precision not null check (longitude between -180 and 180),
  created_at timestamptz not null default now()
);

create table public.rankings (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles on delete cascade,
  restaurant_id uuid not null references public.restaurants,
  category public.place_category not null,
  bucket public.bucket not null,
  position integer not null check (position >= 0),
  notes text not null default '' check (char_length(notes) <= 2000),
  dishes text[] not null default '{}' check (cardinality(dishes) <= 20),
  -- When it was first ranked
  ranked_at timestamptz not null default now(),
  -- When it was last ranked or re-ranked. Editing details doesn't change it.
  updated_at timestamptz not null default now(),
  -- Set for Beli imports, which stay out of the Feed until re-ranked
  imported_at timestamptz,
  unique (user_id, restaurant_id),
  constraint rankings_position_key unique (user_id, category, bucket, position)
    deferrable initially deferred
);
create index rankings_feed_idx on public.rankings (user_id, updated_at desc, id desc);
create index rankings_restaurant_idx on public.rankings (restaurant_id);

-- Storage paths are derived: <ranking_id>/<id>.jpg and <ranking_id>/<id>-thumb.jpg in
-- ranking-photos
create table public.ranking_photos (
  id uuid primary key,
  ranking_id uuid not null references public.rankings on delete cascade,
  sort_order integer not null,
  width integer check (width > 0),
  height integer check (height > 0),
  created_at timestamptz not null default now(),
  unique (ranking_id, sort_order)
);

create table public.bookmarks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles on delete cascade,
  restaurant_id uuid not null references public.restaurants,
  category public.place_category not null,
  created_at timestamptz not null default now(),
  unique (user_id, restaurant_id)
);
create index bookmarks_feed_idx on public.bookmarks (user_id, created_at desc, id desc);
create index bookmarks_restaurant_idx on public.bookmarks (restaurant_id);

create table public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references public.profiles on delete cascade,
  ranking_id uuid references public.rankings on delete cascade,
  reported_user_id uuid references public.profiles on delete cascade,
  reason public.report_reason not null,
  created_at timestamptz not null default now(),
  check (num_nonnulls(ranking_id, reported_user_id) = 1)
);
create index reports_reporter_idx on public.reports (reporter_id, ranking_id);

create table public.inbox_items (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references public.profiles on delete cascade,
  actor_id uuid not null references public.profiles on delete cascade,
  kind public.inbox_kind not null,
  ranking_id uuid references public.rankings on delete cascade,
  bookmark_id uuid references public.bookmarks on delete cascade,
  created_at timestamptz not null default now(),
  unique nulls not distinct (recipient_id, actor_id, kind, ranking_id, bookmark_id)
);
create index inbox_items_recipient_idx
  on public.inbox_items (recipient_id, created_at desc, id desc);

-- Push tokens for plan 08. A token belongs to whoever registered it last.
create table public.device_tokens (
  token text primary key check (char_length(token) <= 200),
  user_id uuid not null references public.profiles on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index device_tokens_user_idx on public.device_tokens (user_id);

-- Storage deletions waiting for the purge Edge Function. Keys and prefixes start with their
-- bucket, like ranking-photos/<ranking>/. Account jobs also delete the auth user.
create table private.purge_jobs (
  id bigint generated always as identity primary key,
  kind text not null check (kind in ('account', 'ranking', 'photo', 'avatar')),
  keys text[] not null default '{}',
  prefixes text[] not null default '{}',
  user_id uuid,
  attempts integer not null default 0,
  run_after timestamptz not null default now(),
  leased_until timestamptz,
  last_error text,
  created_at timestamptz not null default now(),
  check (kind <> 'account' or user_id is not null)
);
create index purge_jobs_due_idx on private.purge_jobs (run_after);
