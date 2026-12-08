-- can_see, RLS on every table, and that clients can only write through RPCs
begin;
select plan(30);

\ir helpers/setup.psql

insert into ids values
  ('me', tests.make_user('myself')),
  ('public', tests.make_user('public_one')),
  ('private', tests.make_user('private_one', true)),
  ('friend', tests.make_user('friend', true)),
  ('blocker', tests.make_user('blocker')),
  ('deleted', tests.make_user('deleted'));

-- Each person has one ranking, a bookmark, and a photo
select tests.rank_as(id, 'place-' || name) from ids;
insert into public.bookmarks (user_id, restaurant_id, category)
select p.id, (select id from public.restaurants where apple_place_id = 'place-me'), 'restaurant'
from public.profiles p where p.id <> tests.id('me');
insert into public.ranking_photos (id, ranking_id, sort_order)
select gen_random_uuid(), r.id, 0 from public.rankings r;

insert into public.follows (follower_id, followee_id, status)
values (tests.id('me'), tests.id('friend'), 'accepted'),
  (tests.id('me'), tests.id('private'), 'pending');
insert into public.blocks (blocker_id, blocked_id) values (tests.id('blocker'), tests.id('me'));
update public.profiles set deleted_at = now() where id = tests.id('deleted');

select ok(public.can_see(tests.id('me'), tests.id('me')), 'you can see yourself');
select ok(public.can_see(tests.id('me'), tests.id('public')), 'you can see a public account');
select ok(not public.can_see(tests.id('me'), tests.id('private')),
  'a pending request does not show a private account');
select ok(public.can_see(tests.id('me'), tests.id('friend')),
  'an accepted follow shows a private account');
select ok(
  not public.can_see(tests.id('me'), tests.id('blocker')), 'someone who blocked you is hidden'
);
select ok(not public.can_see(tests.id('blocker'), tests.id('me')), 'someone you blocked is hidden');
select ok(not public.can_see(tests.id('me'), tests.id('deleted')), 'deleted accounts are hidden');

select tests.act_as(tests.id('me'));

select is(
  (select array_agg(handle order by handle) from public.profiles),
  array['friend', 'myself', 'private_one', 'public_one'],
  'profiles hide blocked and deleted accounts but show private ones'
);
select is(
  (select array_agg(user_id order by user_id) from public.rankings),
  (select array_agg(id order by id) from ids where name in ('me', 'public', 'friend')),
  'rankings follow can_see'
);
select is((select count(*)::integer from public.ranking_photos), 3, 'photos follow their ranking');
select is(
  (select count(*)::integer from public.bookmarks),
  2,
  'bookmarks follow can_see'
);
select is(
  (select count(*)::integer from public.blocks), 0, 'the blocked person does not see the block'
);
select is(
  (select count(*)::integer from public.follows),
  2,
  'you see your own follows and requests'
);
select is(
  (select count(*)::integer from public.restaurants), 6, 'restaurants are visible to everyone'
);

reset role;
select tests.act_as(tests.id('blocker'));
select is((select count(*)::integer from public.blocks), 1, 'the blocker sees their block');

reset role;
select tests.act_as(tests.id('public'));
select is(
  (select count(*)::integer from public.follows),
  0,
  'a private account''s follows and requests are hidden from others'
);

reset role;
insert into public.reports (reporter_id, reported_user_id, reason)
values (tests.id('public'), tests.id('friend'), 'spam');
insert into public.inbox_items (recipient_id, actor_id, kind)
values (tests.id('public'), tests.id('friend'), 'new_follower');
insert into public.device_tokens (token, user_id) values ('token-public', tests.id('public'));

select tests.act_as(tests.id('me'));
select is(
  (select count(*)::integer from public.reports), 0, 'reports are only visible to the reporter'
);
select is(
  (select count(*)::integer from public.inbox_items), 0,
  'inbox items are only visible to the recipient'
);
select is(
  (select count(*)::integer from public.device_tokens), 0,
  'device tokens are only visible to the owner'
);

select throws_ok(
  $$select activity_seen_at from public.profiles$$,
  '42501', null, 'private profile columns are not readable'
);
select throws_ok(
  $$insert into public.rankings (user_id, restaurant_id, category, bucket, position)
    select (select auth.uid()), id, 'restaurant', 'like', 5 from public.restaurants limit 1$$,
  '42501', null, 'clients cannot insert rankings'
);
select throws_ok(
  $$update public.profiles set is_private = true$$,
  '42501', null, 'clients cannot update profiles'
);
select throws_ok($$delete from public.follows$$, '42501', null, 'clients cannot delete follows');
select throws_ok(
  $$insert into public.restaurants (apple_place_id, name, latitude, longitude)
    values ('x', 'x', 0, 0)$$,
  '42501', null, 'clients cannot insert restaurants'
);
select throws_ok(
  $$select * from private.purge_jobs$$, '42501', null, 'the private schema is closed'
);
select throws_ok($$select private.caller()$$, '42501', null, 'private functions are closed');
select throws_ok(
  $$select * from public.purge_claim(1)$$,
  '42501', null, 'only the service role can work the purge queue'
);

reset role;
select set_config('request.jwt.claims', '{"role": "anon"}', true);
set local role anon;
select throws_ok(
  $$select * from public.rankings$$, '42501', null, 'anonymous clients read nothing'
);
select throws_ok(
  $$select public.follow(gen_random_uuid())$$,
  '42501', null, 'anonymous clients call nothing'
);

reset role;
select tests.act_as(tests.id('deleted'));
select throws_ok(
  $$select tests.rank('another-place')$$,
  '28000', 'account_deleted', 'deleted callers are rejected'
);

select * from finish();
rollback;
