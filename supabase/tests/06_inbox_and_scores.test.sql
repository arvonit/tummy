-- Inbox triggers and reads, mirroring ActivityItem.items, plus place_scores
begin;
select plan(23);

\ir helpers/setup.psql

select tests.add_user('me'), tests.add_user('friend'), tests.add_user('stranger');
select tests.add_user('pal'), tests.add_user('newbie'), tests.add_user('host');
select tests.add_user('critic1'), tests.add_user('critic2'), tests.add_user('critic3');
insert into public.follows (follower_id, followee_id, status)
values (tests.id('me'), tests.id('friend'), 'accepted'),
  (tests.id('me'), tests.id('pal'), 'accepted');

-- now() is fixed inside a transaction, so these rankings get explicit times
create function tests.add_ranking(
  name text,
  place text,
  hours_ago integer,
  imported boolean default false,
  list public.bucket default 'like'
) returns uuid
language plpgsql as $$
declare
  at_time timestamptz := now() - (hours_ago || ' hours')::interval;
  result uuid;
begin
  insert into public.rankings (
    user_id, restaurant_id, category, bucket, position, ranked_at, updated_at, imported_at
  )
  values (
    tests.id(name),
    private.upsert_restaurant(place, place, null, '', 1, 1),
    'restaurant',
    list,
    (select count(*) from public.rankings where user_id = tests.id(name) and bucket = list),
    at_time,
    at_time,
    case when imported then at_time end
  )
  returning id into result;
  return result;
end;
$$;

create function tests.inbox(recipient text) returns text[]
language sql as $$
  select coalesce(array_agg(
    i.kind || ':' || p.handle || coalesce(':' || r.apple_place_id, '')
    order by i.created_at desc, i.kind
  ), '{}')
  from public.inbox_items i
  join public.profiles p on p.id = i.actor_id
  left join public.rankings k on k.id = i.ranking_id
  left join public.bookmarks b on b.id = i.bookmark_id
  left join public.restaurants r on r.id = coalesce(k.restaurant_id, b.restaurant_id)
  where i.recipient_id = tests.id(recipient)
$$;

-- Place activity
select tests.add_ranking('me', 'shared', 5);
select tests.add_ranking('friend', 'shared', 4);
select tests.add_ranking('stranger', 'shared', 4);
select tests.add_ranking('friend', 'early', 6);
select tests.add_ranking('me', 'early', 5);
select tests.add_ranking('friend', 'imported', 3, true);
select tests.add_ranking('me', 'imported', 6);

insert into public.bookmarks (user_id, restaurant_id, category, created_at)
values (tests.id('me'), private.upsert_restaurant('wanted', 'wanted', null, '', 1, 1), 'restaurant',
  now() - interval '5 hours');
select tests.add_ranking('friend', 'wanted', 2);

insert into public.bookmarks (user_id, restaurant_id, category, created_at)
values (tests.id('pal'), (select id from public.restaurants where apple_place_id = 'shared'),
  'restaurant', now() - interval '1 hour');

select is(
  tests.inbox('me'),
  array[
    'bookmarked_your_place:h_pal:shared',
    'ranked_your_bookmark:h_friend:wanted',
    'ranked_your_place:h_friend:shared'
  ],
  'place activity comes from people you follow who acted after you'
);
select ok(
  not exists (select 1 from public.inbox_items where actor_id = tests.id('stranger')),
  'people you don''t follow make no place activity'
);

-- Re-ranks are updates, so they never count
update public.rankings set updated_at = now()
where id = tests.ranking_of(tests.id('friend'), 'early');
select is(array_length(tests.inbox('me'), 1), 3, 're-ranks add nothing');

-- Follow activity
select tests.act_as(tests.id('newbie'));
select public.follow(tests.id('me'));
select tests.act_as_admin();
select ok(
  'new_follower:h_newbie' = any(tests.inbox('me')),
  'a new follower tells the person followed'
);

update public.profiles set is_private = true where id = tests.id('host');
select tests.act_as(tests.id('newbie'));
select public.follow(tests.id('host'));
select tests.act_as_admin();
select is(tests.inbox('host'), '{}'::text[], 'a pending request writes nothing');
select tests.act_as(tests.id('host'));
select public.approve_request(tests.id('newbie'));
select tests.act_as_admin();
select is(tests.inbox('host'), array['new_follower:h_newbie'], 'approving tells the approver');
select is(tests.inbox('newbie'), array['accepted_request:h_host'], 'and the person who asked');

select tests.act_as(tests.id('newbie'));
select public.unfollow(tests.id('host'));
select tests.act_as_admin();
select is(tests.inbox('host'), '{}'::text[], 'unfollowing takes back the follow items');
select is(tests.inbox('newbie'), '{}'::text[], 'on both sides');
update public.profiles set is_private = false where id = tests.id('host');

-- Reading the inbox
select tests.act_as(tests.id('me'));
select is(
  (select array_agg(kind::text order by created_at desc, id desc) from public.inbox_page()),
  array['new_follower', 'bookmarked_your_place', 'ranked_your_bookmark', 'ranked_your_place'],
  'inbox_page returns your items newest first'
);
select ok(
  (select score is not null and my_score is not null and my_bucket = 'like'
   from public.inbox_page() where kind = 'ranked_your_place'),
  'ranked_your_place carries both scores'
);
select is(
  (select count(*)::integer from public.inbox_page(page_size => 2)),
  2,
  'inbox_page pages'
);

select public.report('spam', ranking_id => tests.ranking_of(tests.id('friend'), 'wanted'));
select ok(
  not exists (select 1 from public.inbox_page() where kind = 'ranked_your_bookmark'),
  'rankings you reported drop out'
);

select tests.act_as_admin();
insert into public.blocks (blocker_id, blocked_id) values (tests.id('pal'), tests.id('me'));
select tests.act_as(tests.id('me'));
select ok(
  not exists (select 1 from public.inbox_page() where actor_id = tests.id('pal')),
  'people who blocked you drop out'
);

select tests.act_as_admin();
delete from public.rankings where id = tests.ranking_of(tests.id('friend'), 'shared');
select ok(
  not ('ranked_your_place:h_friend:shared' = any(tests.inbox('me'))),
  'deleting a ranking removes its items'
);

-- Unread activity
select tests.act_as_admin();
update public.profiles set activity_seen_at = now() - interval '1 day' where id = tests.id('me');
select tests.act_as(tests.id('me'));
select ok(public.has_unread_activity(), 'new items are unread');
select public.mark_activity_seen();
select tests.act_as_admin();
update public.profiles set activity_seen_at = now() + interval '1 second' where id = tests.id('me');
select tests.act_as(tests.id('me'));
select ok(not public.has_unread_activity(), 'seen items are read');
select tests.act_as_admin();
update public.profiles set is_private = true where id = tests.id('me');
update public.profiles set activity_seen_at = now() - interval '1 second' where id = tests.id('me');
select tests.act_as(tests.id('stranger'));
select public.follow(tests.id('me'));
select tests.act_as(tests.id('me'));
select ok(public.has_unread_activity(), 'a new follow request is unread');

-- Place scores, from critics with one ranking each: like 8.25, fine 5.25, dislike 2
select tests.act_as_admin();
insert into public.follows (follower_id, followee_id, status)
values (tests.id('me'), tests.id('critic1'), 'accepted'),
  (tests.id('me'), tests.id('critic2'), 'accepted');
select tests.add_ranking('critic1', 'scored', 2);
select tests.add_ranking('critic2', 'scored', 2, false, 'fine');
select tests.act_as(tests.id('me'));
select is(
  (select array[friends_count::text, community_count::text, (community_score is null)::text]
   from public.place_scores('scored')),
  array['2', '2', 'true'],
  'two rankings give a friends average but no community score'
);
select ok(
  (select abs(friends_score - (8.25 + 5.25) / 2) < 1e-9 from public.place_scores('scored')),
  'the friends score averages each friend''s score'
);
select is(
  (select my_score from public.place_scores('scored')),
  null,
  'there is no score of your own until you rank it'
);

select tests.act_as_admin();
select tests.add_ranking('critic3', 'scored', 1, false, 'dislike');
select tests.act_as(tests.id('me'));
select ok(
  (select abs(community_score - (8.25 + 5.25 + 2) / 3) < 1e-9 from public.place_scores('scored')),
  'three rankings from anyone give a community score'
);

select tests.act_as_admin();
update public.profiles set deleted_at = now() where id = tests.id('critic3');
select tests.act_as(tests.id('me'));
select is(
  (select community_score from public.place_scores('scored')),
  null,
  'deleted accounts don''t count'
);

select * from finish();
rollback;
