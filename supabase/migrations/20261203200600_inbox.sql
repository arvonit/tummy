-- The activity inbox, mirroring ActivityItem.items. Triggers write rows in the same transaction.
-- Place activity counts only people the recipient follows. Pending requests are read live.

-- A first, non-imported ranking tells followers who ranked the place earlier, or else who
-- bookmarked it earlier. Re-ranks are updates, so they never count.
create function private.inbox_on_ranking() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.imported_at is not null then
    return null;
  end if;

  insert into public.inbox_items (recipient_id, actor_id, kind, ranking_id, created_at)
  select
    f.follower_id,
    new.user_id,
    case when mine.id is not null then 'ranked_your_place' else 'ranked_your_bookmark' end
      ::public.inbox_kind,
    new.id,
    new.ranked_at
  from public.follows f
  left join public.rankings mine
    on mine.user_id = f.follower_id
   and mine.restaurant_id = new.restaurant_id
   and mine.ranked_at < new.ranked_at
  left join public.bookmarks saved
    on saved.user_id = f.follower_id
   and saved.restaurant_id = new.restaurant_id
   and saved.created_at < new.ranked_at
  where f.followee_id = new.user_id
    and f.status = 'accepted'
    and (mine.id is not null or saved.id is not null)
  on conflict do nothing;
  return null;
end;
$$;

create trigger inbox_on_ranking after insert on public.rankings
for each row execute function private.inbox_on_ranking();

-- A bookmark tells followers who have ranked the place
create function private.inbox_on_bookmark() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.inbox_items (recipient_id, actor_id, kind, bookmark_id, created_at)
  select f.follower_id, new.user_id, 'bookmarked_your_place', new.id, new.created_at
  from public.follows f
  where f.followee_id = new.user_id
    and f.status = 'accepted'
    and exists (
      select 1 from public.rankings r
      where r.user_id = f.follower_id and r.restaurant_id = new.restaurant_id
    )
  on conflict do nothing;
  return null;
end;
$$;

create trigger inbox_on_bookmark after insert on public.bookmarks
for each row execute function private.inbox_on_bookmark();

-- An accepted follow tells the followee, and an approved request also tells the follower
create function private.inbox_on_follow() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.status <> 'accepted' or (tg_op = 'UPDATE' and old.status = 'accepted') then
    return null;
  end if;

  insert into public.inbox_items (recipient_id, actor_id, kind, created_at)
  values (
    new.followee_id, new.follower_id, 'new_follower', coalesce(new.accepted_at, new.created_at)
  )
  on conflict do nothing;

  if new.accepted_at is not null then
    insert into public.inbox_items (recipient_id, actor_id, kind, created_at)
    values (new.follower_id, new.followee_id, 'accepted_request', new.accepted_at)
    on conflict do nothing;
  end if;
  return null;
end;
$$;

create trigger inbox_on_follow after insert or update of status on public.follows
for each row execute function private.inbox_on_follow();

-- Unfollowing, declining, removing, or blocking takes back the pair's follow items
create function private.inbox_on_unfollow() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  delete from public.inbox_items
  where (recipient_id = old.followee_id and actor_id = old.follower_id and kind = 'new_follower')
     or (recipient_id = old.follower_id and actor_id = old.followee_id
         and kind = 'accepted_request');
  return null;
end;
$$;

create trigger inbox_on_unfollow after delete on public.follows
for each row execute function private.inbox_on_unfollow();

-- Your inbox, newest first, 30 at a time by keyset on (created_at, id). Items from people you
-- can no longer see, and rankings you reported, drop out. ranked_your_place also returns your
-- ranking of the place.
create function public.inbox_page(
  before_at timestamptz default null,
  before_id uuid default null,
  page_size integer default 30
)
returns table (
  id uuid,
  kind public.inbox_kind,
  created_at timestamptz,
  actor_id uuid,
  actor_name text,
  actor_handle text,
  actor_avatar_updated_at timestamptz,
  ranking_id uuid,
  bookmark_id uuid,
  category public.place_category,
  bucket public.bucket,
  score double precision,
  restaurant_id uuid,
  apple_place_id text,
  restaurant_name text,
  cuisine text,
  neighborhood text,
  latitude double precision,
  longitude double precision,
  my_ranking_id uuid,
  my_bucket public.bucket,
  my_score double precision
)
language sql stable set search_path = '' as $$
  select
    i.id,
    i.kind,
    i.created_at,
    actor.id,
    actor.name,
    actor.handle,
    actor.avatar_updated_at,
    r.id,
    b.id,
    coalesce(r.category, b.category),
    r.bucket,
    case when r.id is not null
      then public.ranking_score(r.user_id, r.category, r.bucket, r.position)
    end,
    place.id,
    place.apple_place_id,
    place.name,
    place.cuisine,
    place.neighborhood,
    place.latitude,
    place.longitude,
    mine.id,
    mine.bucket,
    case when mine.id is not null
      then public.ranking_score(mine.user_id, mine.category, mine.bucket, mine.position)
    end
  from public.inbox_items i
  join public.profiles actor on actor.id = i.actor_id
  left join public.rankings r on r.id = i.ranking_id
  left join public.bookmarks b on b.id = i.bookmark_id
  left join public.restaurants place on place.id = coalesce(r.restaurant_id, b.restaurant_id)
  left join public.rankings mine
    on i.kind = 'ranked_your_place'
   and mine.user_id = i.recipient_id
   and mine.restaurant_id = r.restaurant_id
  where i.recipient_id = (select auth.uid())
    and public.can_see(i.recipient_id, i.actor_id)
    and (i.ranking_id is null or r.id is not null)
    and (i.bookmark_id is null or b.id is not null)
    and (i.kind <> 'ranked_your_place' or mine.id is not null)
    and not exists (
      select 1 from public.reports rp
      where rp.reporter_id = i.recipient_id and rp.ranking_id = i.ranking_id
    )
    and (before_at is null or (i.created_at, i.id) < (before_at, before_id))
  order by i.created_at desc, i.id desc
  limit least(greatest(page_size, 1), 100)
$$;

-- People asking to follow you, newest first
create function public.pending_requests()
returns table (
  user_id uuid, name text, handle text, avatar_updated_at timestamptz, created_at timestamptz
)
language sql stable set search_path = '' as $$
  select p.id, p.name, p.handle, p.avatar_updated_at, f.created_at
  from public.follows f
  join public.profiles p on p.id = f.follower_id
  where f.followee_id = (select auth.uid()) and f.status = 'pending'
  order by f.created_at desc
$$;

-- True when a request or inbox item arrived since you last opened the inbox
create function public.has_unread_activity() returns boolean
language sql stable security definer set search_path = '' as $$
  with me as (
    select id, activity_seen_at from public.profiles where id = (select auth.uid())
  )
  select exists (
    select 1 from public.inbox_items i, me
    where i.recipient_id = me.id
      and i.created_at > me.activity_seen_at
      and public.can_see(me.id, i.actor_id)
  ) or exists (
    select 1 from public.follows f, me
    where f.followee_id = me.id and f.status = 'pending' and f.created_at > me.activity_seen_at
  )
$$;

grant execute on function public.inbox_page(timestamptz, uuid, integer) to authenticated;
grant execute on function public.pending_requests() to authenticated;
grant execute on function public.has_unread_activity() to authenticated;
