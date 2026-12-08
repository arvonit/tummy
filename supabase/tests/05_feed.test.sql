-- feed_page, mirroring FeedItem.items and AppContext.feedItems
begin;
select plan(14);

\ir helpers/setup.psql

select tests.add_user('me'), tests.add_user('friend'), tests.add_user('stranger');
select tests.add_user('close', true), tests.add_user('locked', true);
select tests.add_user('blocker'), tests.add_user('gone'), tests.add_user('importer');

insert into public.follows (follower_id, followee_id, status)
select tests.id('me'), tests.id(name), 'accepted'
from unnest(array['friend', 'close', 'blocker', 'gone', 'importer']) name;
insert into public.follows (follower_id, followee_id, status)
values (tests.id('me'), tests.id('locked'), 'pending');
insert into public.blocks (blocker_id, blocked_id) values (tests.id('blocker'), tests.id('me'));

-- One ranking each, an hour apart, newest last in this list
select tests.rank_as(tests.id(name), name || '-place')
from unnest(array['me', 'friend', 'stranger', 'close', 'locked', 'blocker', 'gone']) name;
update public.rankings k
set ranked_at = now() - (r.age || ' hours')::interval,
  updated_at = now() - (r.age || ' hours')::interval
from (values ('me', 7), ('friend', 6), ('stranger', 5), ('close', 4), ('locked', 3), ('blocker', 2),
  ('gone', 1)) r(name, age)
where k.user_id = tests.id(r.name);
update public.profiles set deleted_at = now() where id = tests.id('gone');

-- The feed as a list of "kind:place" or "import:count"
create function tests.feed(page_size integer default 30) returns text[]
language sql as $$
  select array_agg(
    kind || ':' || coalesce(apple_place_id, import_count::text) order by sort_at desc, id desc
  )
  from public.feed_page(page_size => page_size)
$$;
grant execute on function tests.feed(integer) to authenticated;

select tests.act_as(tests.id('me'));
select is(
  tests.feed(),
  array['ranking:close-place', 'ranking:friend-place', 'ranking:me-place'],
  'the feed shows you and people you follow and can see, newest first'
);
select ok(
  not ('ranking:stranger-place' = any(tests.feed())), 'people you don''t follow are hidden'
);
select ok(not ('ranking:locked-place' = any(tests.feed())), 'a pending request shows nothing');
select ok(not ('ranking:blocker-place' = any(tests.feed())), 'blocked people are hidden');
select ok(not ('ranking:gone-place' = any(tests.feed())), 'deleted accounts are hidden');

select public.report('spam', ranking_id => tests.ranking_of(tests.id('close'), 'close-place'));
select is(
  tests.feed(),
  array['ranking:friend-place', 'ranking:me-place'],
  'rankings you reported are hidden'
);

-- Re-ranking moves to the top
select tests.rank_as(tests.id('me'), 'me-place', 0);
select tests.act_as(tests.id('me'));
select is(
  (select array[kind, apple_place_id, is_re_ranked::text] from public.feed_page(page_size => 1)),
  array['ranking', 'me-place', 'true'],
  'a re-rank moves to the top and says so'
);
select ok(
  (select score between 6.5 and 10 from public.feed_page() where apple_place_id = 'friend-place'),
  'rankings carry their live score'
);

-- now() is fixed inside a transaction, so later events are spaced out by hand
select tests.act_as_admin();
update public.rankings set updated_at = now() - interval '30 minutes'
where id = tests.ranking_of(tests.id('me'), 'me-place');

-- Bookmarks
select tests.act_as(tests.id('friend'));
select public.add_bookmark('wanted', 'Wanted', null, '', 40.7, -74, 'cafe');
select tests.act_as(tests.id('me'));
select is(tests.feed(1), array['bookmark:wanted'], 'bookmarks show in the feed');

-- Imports collapse into one item until they're re-ranked
select tests.act_as_admin();
update public.bookmarks set created_at = now() - interval '10 minutes';
select tests.act_as(tests.id('importer'));
select public.import_rankings($$[
  {"apple_place_id": "i1", "name": "One", "latitude": 1, "longitude": 1, "category": "bar",
   "bucket": "like", "position": 0},
  {"apple_place_id": "i2", "name": "Two", "latitude": 1, "longitude": 1, "category": "bar",
   "bucket": "like", "position": 1}
]$$::jsonb);
select tests.act_as(tests.id('me'));
select is(tests.feed(1), array['import:2'], 'an import shows as one summary');
select ok(
  not ('ranking:i1' = any(tests.feed())) and not ('ranking:i2' = any(tests.feed())),
  'imported rankings stay out'
);

select tests.act_as_admin();
update public.rankings set updated_at = now() + interval '1 second'
where id = tests.ranking_of(tests.id('importer'), 'i1');
select tests.act_as(tests.id('me'));
select is(
  tests.feed(2),
  array['ranking:i1', 'import:2'],
  'a re-ranked import joins the feed, and the summary still counts it'
);

-- Photos come back in order
select tests.act_as_admin();
insert into public.ranking_photos (id, ranking_id, sort_order)
values (
    '00000000-0000-0000-0000-000000000002', tests.ranking_of(tests.id('friend'), 'friend-place'), 0
  ),
  ('00000000-0000-0000-0000-000000000001', tests.ranking_of(tests.id('friend'), 'friend-place'), 1);
select tests.act_as(tests.id('me'));
select is(
  (select photo_ids from public.feed_page() where apple_place_id = 'friend-place'),
  array['00000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-000000000001']::uuid[],
  'photo IDs come back in order'
);

-- Paging by keyset covers everything once
create temporary table pages (kind text, id uuid, sort_at timestamptz);
do $$
declare
  last_at timestamptz;
  last_id uuid;
  added integer;
begin
  loop
    insert into pages
    select kind, id, sort_at from public.feed_page(last_at, last_id, 2);
    get diagnostics added = row_count;
    exit when added = 0;
    select sort_at, id into last_at, last_id from pages order by sort_at, id limit 1;
  end loop;
end;
$$;
select results_eq(
  $$select kind, id from pages order by sort_at desc, id desc$$,
  $$select kind, id from public.feed_page() order by sort_at desc, id desc$$,
  'paging two at a time returns every item once, in order'
);

select * from finish();
rollback;
