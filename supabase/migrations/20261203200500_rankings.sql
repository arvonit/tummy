-- Rankings and bookmarks, mirroring RankingStore and BookmarkStore in app/Tummy/Stores

-- The shared row for an Apple Maps place. The first caller's details win, except a missing cuisine.
create function private.upsert_restaurant(
  apple_place_id text,
  name text,
  cuisine text,
  neighborhood text,
  latitude double precision,
  longitude double precision
) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  result uuid;
begin
  insert into public.restaurants as r
    (apple_place_id, name, cuisine, neighborhood, latitude, longitude)
  values (
    upsert_restaurant.apple_place_id,
    upsert_restaurant.name,
    nullif(upsert_restaurant.cuisine, ''),
    coalesce(upsert_restaurant.neighborhood, ''),
    upsert_restaurant.latitude,
    upsert_restaurant.longitude
  )
  on conflict on constraint restaurants_apple_place_id_key
  do update set cuisine = coalesce(r.cuisine, excluded.cuisine)
  returning r.id into result;
  return result;
end;
$$;

-- Puts the place at at_position (0 = worst) in your category and bucket, shifting the rest up.
-- Re-ranking keeps the ranking's ID and ranked_at, moves it to the top of the Feed, and can
-- change its category or bucket. Ranking a place removes your bookmark of it.
create function public.rank(
  apple_place_id text,
  name text,
  cuisine text,
  neighborhood text,
  latitude double precision,
  longitude double precision,
  category public.place_category,
  bucket public.bucket,
  at_position integer,
  notes text default '',
  dishes text[] default '{}'
) returns public.rankings
language plpgsql security definer set search_path = '' as $$
declare
  me uuid := private.caller();
  place_id uuid;
  existing public.rankings;
  list_count integer;
  result public.rankings;
begin
  -- One rank at a time per person, so concurrent calls can't interleave their shifts
  perform pg_advisory_xact_lock(hashtextextended('rank:' || me, 0));

  place_id := private.upsert_restaurant(
    rank.apple_place_id, rank.name, rank.cuisine, rank.neighborhood, rank.latitude, rank.longitude
  );

  select * into existing from public.rankings r
  where r.user_id = me and r.restaurant_id = place_id
  for update;

  if existing.id is not null then
    -- Close the gap it leaves in its old list
    update public.rankings r
    set position = r.position - 1
    where r.user_id = me
      and r.category = existing.category
      and r.bucket = existing.bucket
      and r.position > existing.position;
  end if;

  select count(*) into list_count from public.rankings r
  where r.user_id = me
    and r.category = rank.category
    and r.bucket = rank.bucket
    and r.id is distinct from existing.id;

  if rank.at_position is null or rank.at_position < 0 or rank.at_position > list_count then
    raise exception 'invalid_position' using errcode = 'P0001';
  end if;

  update public.rankings r
  set position = r.position + 1
  where r.user_id = me
    and r.category = rank.category
    and r.bucket = rank.bucket
    and r.position >= rank.at_position
    and r.id is distinct from existing.id;

  if existing.id is not null then
    update public.rankings r
    set category = rank.category,
        bucket = rank.bucket,
        position = rank.at_position,
        notes = coalesce(rank.notes, ''),
        dishes = coalesce(rank.dishes, '{}'),
        updated_at = now()
    where r.id = existing.id
    returning * into result;
  else
    insert into public.rankings (user_id, restaurant_id, category, bucket, position, notes, dishes)
    values (
      me, place_id, rank.category, rank.bucket, rank.at_position,
      coalesce(rank.notes, ''), coalesce(rank.dishes, '{}')
    )
    returning * into result;
  end if;

  delete from public.bookmarks b where b.user_id = me and b.restaurant_id = place_id;
  return result;
end;
$$;

-- Changes notes, dishes, and photos without moving the ranking in the Feed. photos is the full
-- list in order, as [{"id": uuid, "width": int, "height": int}], after uploading through
-- Storage. Photos left out are deleted and purged from Storage.
create function public.update_details(
  ranking_id uuid,
  notes text,
  dishes text[],
  photos jsonb default '[]'
) returns void
language plpgsql security definer set search_path = '' as $$
declare
  me uuid := private.caller();
begin
  if not exists (
    select 1 from public.rankings r where r.id = update_details.ranking_id and r.user_id = me
  ) then
    raise exception 'not_found' using errcode = 'P0002';
  end if;
  if jsonb_typeof(photos) <> 'array' or jsonb_array_length(photos) > 10 then
    raise exception 'invalid_photos' using errcode = 'P0001';
  end if;

  update public.rankings r
  set notes = coalesce(update_details.notes, ''), dishes = coalesce(update_details.dishes, '{}')
  where r.id = update_details.ranking_id;

  delete from public.ranking_photos p
  where p.ranking_id = update_details.ranking_id
    and p.id not in (select (e ->> 'id')::uuid from jsonb_array_elements(photos) e);

  -- Clear sort orders first so reordering can't collide with the unique (ranking, sort_order)
  update public.ranking_photos p set sort_order = -1 - p.sort_order
  where p.ranking_id = update_details.ranking_id;

  insert into public.ranking_photos as p (id, ranking_id, sort_order, width, height)
  select
    (e ->> 'id')::uuid,
    update_details.ranking_id,
    (ordinality - 1)::integer,
    (e ->> 'width')::integer,
    (e ->> 'height')::integer
  from jsonb_array_elements(photos) with ordinality as t(e, ordinality)
  on conflict (id) do update
  set sort_order = excluded.sort_order, width = excluded.width, height = excluded.height
  where p.ranking_id = excluded.ranking_id;
end;
$$;

-- Adds a Beli import to an account with no rankings. Each item has the rank() place fields plus
-- category, bucket, position, notes, and ranked_at. Positions must run 0..n-1 in each list.
-- Imports stay out of the Feed and the inbox until they're re-ranked.
create function public.import_rankings(rankings jsonb) returns integer
language plpgsql security definer set search_path = '' as $$
declare
  me uuid := private.caller();
  item jsonb;
  imported integer := 0;
begin
  perform pg_advisory_xact_lock(hashtextextended('rank:' || me, 0));

  if exists (select 1 from public.rankings r where r.user_id = me) then
    raise exception 'account_has_rankings' using errcode = 'P0001';
  end if;
  if jsonb_typeof(rankings) <> 'array' or jsonb_array_length(rankings) > 2000 then
    raise exception 'invalid_import' using errcode = 'P0001';
  end if;

  for item in select * from jsonb_array_elements(rankings) loop
    insert into public.rankings (
      user_id, restaurant_id, category, bucket, position, notes, ranked_at, updated_at, imported_at
    )
    values (
      me,
      private.upsert_restaurant(
        item ->> 'apple_place_id',
        item ->> 'name',
        item ->> 'cuisine',
        item ->> 'neighborhood',
        (item ->> 'latitude')::double precision,
        (item ->> 'longitude')::double precision
      ),
      (item ->> 'category')::public.place_category,
      (item ->> 'bucket')::public.bucket,
      (item ->> 'position')::integer,
      coalesce(item ->> 'notes', ''),
      coalesce((item ->> 'ranked_at')::timestamptz, now()),
      now(),
      now()
    );
    imported := imported + 1;
  end loop;

  if exists (
    select 1 from (
      select r.position,
        row_number() over (partition by r.category, r.bucket order by r.position) - 1 as expected
      from public.rankings r
      where r.user_id = me
    ) lists
    where lists.position <> lists.expected
  ) then
    raise exception 'invalid_positions' using errcode = 'P0001';
  end if;

  return imported;
end;
$$;

-- Deletes your ranking and closes the gap. A trigger queues its photos for purging.
create function public.delete_ranking(ranking_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  me uuid := private.caller();
  removed public.rankings;
begin
  perform pg_advisory_xact_lock(hashtextextended('rank:' || me, 0));

  delete from public.rankings r
  where r.id = delete_ranking.ranking_id and r.user_id = me
  returning * into removed;

  if removed.id is not null then
    update public.rankings r
    set position = r.position - 1
    where r.user_id = me
      and r.category = removed.category
      and r.bucket = removed.bucket
      and r.position > removed.position;
  end if;
end;
$$;

-- Saves a place to Want to Try. Saving it again returns the existing bookmark.
create function public.add_bookmark(
  apple_place_id text,
  name text,
  cuisine text,
  neighborhood text,
  latitude double precision,
  longitude double precision,
  category public.place_category
) returns public.bookmarks
language plpgsql security definer set search_path = '' as $$
declare
  me uuid := private.caller();
  place_id uuid := private.upsert_restaurant(
    apple_place_id, name, cuisine, neighborhood, latitude, longitude
  );
  result public.bookmarks;
begin
  insert into public.bookmarks (user_id, restaurant_id, category)
  values (me, place_id, add_bookmark.category)
  on conflict (user_id, restaurant_id) do nothing;

  select * into result from public.bookmarks b where b.user_id = me and b.restaurant_id = place_id;
  return result;
end;
$$;

create function public.remove_bookmark(bookmark_id uuid) returns void
language sql security definer set search_path = '' as $$
  delete from public.bookmarks where id = remove_bookmark.bookmark_id and user_id = private.caller()
$$;

grant execute on function public.rank(
  text, text, text, text, double precision, double precision, public.place_category,
  public.bucket, integer, text, text[]
) to authenticated;
grant execute on function public.update_details(uuid, text, text[], jsonb) to authenticated;
grant execute on function public.import_rankings(jsonb) to authenticated;
grant execute on function public.delete_ranking(uuid) to authenticated;
grant execute on function public.add_bookmark(
  text, text, text, text, double precision, double precision, public.place_category
) to authenticated;
grant execute on function public.remove_bookmark(uuid) to authenticated;
