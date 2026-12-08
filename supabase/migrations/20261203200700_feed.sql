-- The Feed, mirroring FeedItem.items: rankings, bookmarks, and one import summary per person,
-- from you and the people you follow, newest first. It runs as the caller, so RLS leaves out
-- anyone you can't see. Pages are keyset on (sort_at, id); pass the last row's values to go on.
create function public.feed_page(
  before_at timestamptz default null,
  before_id uuid default null,
  page_size integer default 30
)
returns table (
  kind text,
  id uuid,
  sort_at timestamptz,
  user_id uuid,
  user_name text,
  user_handle text,
  user_avatar_updated_at timestamptz,
  category public.place_category,
  bucket public.bucket,
  score double precision,
  is_re_ranked boolean,
  notes text,
  dishes text[],
  photo_ids uuid[],
  restaurant_id uuid,
  apple_place_id text,
  restaurant_name text,
  cuisine text,
  neighborhood text,
  latitude double precision,
  longitude double precision,
  import_count integer
)
language sql stable set search_path = '' as $$
  with people as (
    select (select auth.uid()) as id
    union
    select f.followee_id from public.follows f
    where f.follower_id = (select auth.uid()) and f.status = 'accepted'
  ),
  items as (
    -- Imports stay out until they're re-ranked
    select 'ranking' as kind, r.id, r.updated_at as sort_at, r.user_id, r.restaurant_id,
      r.category, r.bucket, r.position, r.notes, r.dishes,
      r.updated_at > r.ranked_at as is_re_ranked,
      null::integer as import_count
    from public.rankings r
    join people on people.id = r.user_id
    where (r.imported_at is null or r.updated_at > r.imported_at)
      and not exists (
        select 1 from public.reports rp
        where rp.reporter_id = (select auth.uid()) and rp.ranking_id = r.id
      )
    union all
    select 'bookmark', b.id, b.created_at, b.user_id, b.restaurant_id,
      b.category, null, null, null, null, null, null
    from public.bookmarks b
    join people on people.id = b.user_id
    union all
    -- One summary per person, keyed by their user ID, counting everything they imported
    select 'import', r.user_id, max(r.imported_at), r.user_id, null,
      null, null, null, null, null, null, count(*)::integer
    from public.rankings r
    join people on people.id = r.user_id
    where r.imported_at is not null
    group by r.user_id
  )
  select
    items.kind,
    items.id,
    items.sort_at,
    items.user_id,
    p.name,
    p.handle,
    p.avatar_updated_at,
    items.category,
    items.bucket,
    case when items.kind = 'ranking'
      then public.ranking_score(items.user_id, items.category, items.bucket, items.position)
    end,
    items.is_re_ranked,
    items.notes,
    items.dishes,
    case when items.kind = 'ranking' then coalesce(
      (select array_agg(ph.id order by ph.sort_order)
       from public.ranking_photos ph where ph.ranking_id = items.id),
      '{}'
    ) end,
    place.id,
    place.apple_place_id,
    place.name,
    place.cuisine,
    place.neighborhood,
    place.latitude,
    place.longitude,
    items.import_count
  from items
  join public.profiles p on p.id = items.user_id
  left join public.restaurants place on place.id = items.restaurant_id
  where before_at is null or (items.sort_at, items.id) < (before_at, before_id)
  order by items.sort_at desc, items.id desc
  limit least(greatest(page_size, 1), 100)
$$;

grant execute on function public.feed_page(timestamptz, uuid, integer) to authenticated;
