-- Ranking and bookmark RPCs, mirroring RankingStoreTests
begin;
select plan(30);

\ir helpers/setup.psql

select tests.add_user('me'), tests.add_user('other');

-- A user's places in one list, worst first
create function tests.list(user_id uuid, list public.bucket default 'like') returns text[]
language sql as $$
  select coalesce(array_agg(r.apple_place_id order by k.position), '{}')
  from public.rankings k join public.restaurants r on r.id = k.restaurant_id
  where k.user_id = list.user_id and k.bucket = list.list
$$;

select tests.rank_as(tests.id('me'), 'a', 0), tests.rank_as(tests.id('me'), 'b', 1);
select tests.rank_as(tests.id('me'), 'c', 2);

select is(tests.list(tests.id('me')), array['a', 'b', 'c'], 'ranks append at the given position');

select tests.rank_as(tests.id('me'), 'd', 1);
select is(
  tests.list(tests.id('me')), array['a', 'd', 'b', 'c'], 'an insert shifts places above it'
);

-- Re-ranking keeps the ID and first date, and moves it to the top of the Feed
update public.rankings
set ranked_at = now() - interval '3 days', updated_at = now() - interval '3 days'
where restaurant_id = (select id from public.restaurants where apple_place_id = 'a');
create temporary table before as
select k.id, k.ranked_at from public.rankings k
join public.restaurants r on r.id = k.restaurant_id where r.apple_place_id = 'a';

select tests.rank_as(tests.id('me'), 'a', 3);
select is(tests.list(tests.id('me')), array['d', 'b', 'c', 'a'], 'a re-rank moves the place');
select is(
  (select k.id from public.rankings k join public.restaurants r on r.id = k.restaurant_id
   where r.apple_place_id = 'a'),
  (select id from before),
  're-ranking keeps the ranking ID'
);
select ok(
  (select k.ranked_at = (select ranked_at from before) and k.updated_at > k.ranked_at
   from public.rankings k join public.restaurants r on r.id = k.restaurant_id
   where r.apple_place_id = 'a'),
  're-ranking keeps ranked_at and bumps updated_at'
);

select tests.rank_as(tests.id('me'), 'b', 0, 'fine');
select is(
  tests.list(tests.id('me')), array['d', 'c', 'a'], 'moving to another bucket closes the gap'
);
select is(tests.list(tests.id('me'), 'fine'), array['b'], 'and adds it to the new bucket');

select tests.rank_as(tests.id('other'), 'x', 0);
select is(tests.list(tests.id('me')), array['d', 'c', 'a'], 'other users'' lists are untouched');
select is(tests.list(tests.id('other')), array['x'], 'each user has their own list');

select tests.act_as(tests.id('me'));
select throws_ok(
  $$select tests.rank('e', 5)$$, 'P0001', 'invalid_position', 'a position past the end is refused'
);
select throws_ok(
  $$select tests.rank('e', -1)$$, 'P0001', 'invalid_position', 'a negative position is refused'
);
select throws_ok($$select tests.rank('c', 3)$$, 'P0001', 'invalid_position',
  'a re-rank cannot leave a gap');

-- Ranking a place removes your bookmark of it
select public.add_bookmark('f', 'f', null, '', 40.7, -74, 'restaurant');
select is(
  (select public.add_bookmark('f', 'f', null, '', 40.7, -74, 'restaurant')).id,
  (select id from public.bookmarks where user_id = tests.id('me')),
  'saving a bookmark again returns the same one'
);
select tests.rank('f', 0);
select is(
  (select count(*)::integer from public.bookmarks where user_id = tests.id('me')),
  0,
  'ranking a place removes your bookmark of it'
);

-- Details change without moving the Feed
select tests.act_as_admin();
create temporary table photo_ids as select gen_random_uuid() as id from generate_series(1, 2);
grant select on photo_ids to authenticated;
create temporary table feed_before as
select updated_at from public.rankings where id = tests.ranking_of(tests.id('me'), 'd');
select tests.act_as(tests.id('me'));

select public.update_details(
  tests.ranking_of(tests.id('me'), 'd'),
  'Great crust',
  array['Margherita'],
  (select jsonb_agg(jsonb_build_object('id', id, 'width', 10, 'height', 10)) from photo_ids)
);
select tests.act_as_admin();
select is(
  (select notes || ' ' || dishes[1] from public.rankings
   where id = tests.ranking_of(tests.id('me'), 'd')),
  'Great crust Margherita',
  'update_details saves notes and dishes'
);
select is(
  (select updated_at from public.rankings where id = tests.ranking_of(tests.id('me'), 'd')),
  (select updated_at from feed_before),
  'update_details does not move the ranking in the Feed'
);
select is(
  (select count(*)::integer from public.ranking_photos
   where ranking_id = tests.ranking_of(tests.id('me'), 'd')),
  2,
  'update_details saves photo rows'
);

select tests.act_as(tests.id('me'));
select public.update_details(
  tests.ranking_of(tests.id('me'), 'd'), '', '{}',
  (select jsonb_agg(jsonb_build_object('id', id))
   from (select id from photo_ids order by id desc limit 1) p)
);
select tests.act_as_admin();
select is(
  (select count(*)::integer from public.ranking_photos
   where ranking_id = tests.ranking_of(tests.id('me'), 'd')),
  1,
  'photos left out are deleted'
);
select is(
  (select count(*)::integer from private.purge_jobs where kind = 'photo'),
  1,
  'a removed photo queues a purge of its two keys'
);

select tests.act_as(tests.id('other'));
select throws_ok(
  format(
    'select public.update_details(%L, %L, %L)', tests.ranking_of(tests.id('me'), 'd'), 'x', '{}'
  ),
  'P0002', 'not_found', 'you cannot edit someone else''s ranking'
);
select lives_ok(
  format('select public.delete_ranking(%L)', tests.ranking_of(tests.id('me'), 'd')),
  'deleting someone else''s ranking does nothing'
);
select tests.act_as_admin();
select ok(tests.ranking_of(tests.id('me'), 'd') is not null, 'and it is still there');

select tests.act_as(tests.id('me'));
select public.delete_ranking(tests.ranking_of(tests.id('me'), 'c'));
select tests.act_as_admin();
select is(tests.list(tests.id('me')), array['f', 'd', 'a'], 'deleting closes the gap');
select is(
  (select count(*)::integer from private.purge_jobs where kind = 'ranking'),
  1,
  'deleting a ranking queues a purge of its prefix'
);

-- Beli imports
select tests.add_user('importer');
select tests.act_as(tests.id('importer'));
select is(
  public.import_rankings($$[
    {"apple_place_id": "i1", "name": "One", "latitude": 1, "longitude": 1, "category": "bar",
     "bucket": "like", "position": 1, "ranked_at": "2025-01-01T00:00:00Z"},
    {"apple_place_id": "i2", "name": "Two", "latitude": 1, "longitude": 1, "category": "bar",
     "bucket": "like", "position": 0},
    {"apple_place_id": "a", "name": "A", "latitude": 1, "longitude": 1, "category": "restaurant",
     "bucket": "fine", "position": 0, "notes": "From Beli"}
  ]$$::jsonb),
  3,
  'an import adds every ranking'
);
select tests.act_as_admin();
select ok(
  (select bool_and(imported_at is not null and updated_at = imported_at) from public.rankings
   where user_id = tests.id('importer')),
  'imports are marked and stay out of the Feed'
);
select is(
  (select ranked_at from public.rankings k join public.restaurants r on r.id = k.restaurant_id
   where r.apple_place_id = 'i1'),
  '2025-01-01T00:00:00Z'::timestamptz,
  'imports keep the Beli date'
);
select tests.act_as(tests.id('importer'));
select throws_ok(
  $$select public.import_rankings('[]')$$,
  'P0001', 'account_has_rankings', 'imports need an empty account'
);

select tests.act_as_admin();
select tests.add_user('gappy');
select tests.act_as(tests.id('gappy'));
select throws_ok(
  $$select public.import_rankings('[{"apple_place_id": "g", "name": "G", "latitude": 1,
    "longitude": 1, "category": "bar", "bucket": "like", "position": 1}]')$$,
  'P0001', 'invalid_positions', 'import positions must run from 0 without gaps'
);

select tests.act_as_admin();
insert into ids values ('signed_up', tests.make_user_raw());
select matches(
  (select handle from public.profiles where id = tests.id('signed_up')),
  '^user_[0-9a-f]{12}$',
  'signing up makes a profile with a placeholder handle'
);

select * from finish();
rollback;
