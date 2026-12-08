-- Follow, block, profile, report, and device RPCs, mirroring UserStoreTests
begin;
select plan(27);

\ir helpers/setup.psql

select tests.add_user('me'), tests.add_user('public'), tests.add_user('private', true);
select tests.add_user('fan'), tests.add_user('another');

create function tests.status(follower uuid, followee uuid) returns public.follow_status
language sql stable as $$
  select status from public.follows where follower_id = follower and followee_id = followee
$$;
grant execute on function tests.status(uuid, uuid) to authenticated;

select tests.act_as(tests.id('me'));
select is(public.follow(tests.id('public')), 'accepted', 'following a public account is accepted');
select is(public.follow(tests.id('private')), 'pending', 'following a private account is pending');
select is(public.follow(tests.id('private')), 'pending', 'following again changes nothing');
select throws_ok(
  format('select public.follow(%L)', tests.id('me')),
  'P0001', 'cannot_follow', 'you cannot follow yourself'
);
select public.unfollow(tests.id('private'));
select is(tests.status(tests.id('me'), tests.id('private')), null, 'unfollowing cancels a request');

-- Requests to a private account
select tests.act_as(tests.id('me'));
select public.follow(tests.id('private'));
select tests.act_as(tests.id('fan'));
select public.follow(tests.id('private'));
select tests.act_as(tests.id('another'));
select public.follow(tests.id('private'));

select tests.act_as(tests.id('private'));
select is(
  (select array_agg(handle order by handle) from public.pending_requests()),
  array['h_another', 'h_fan', 'h_me'],
  'pending requests list everyone waiting'
);
select public.approve_request(tests.id('me'));
select public.decline_request(tests.id('fan'));
select tests.act_as_admin();
select is(
  tests.status(tests.id('me'), tests.id('private')), 'accepted', 'approving accepts a request'
);
select ok(
  (select accepted_at is not null from public.follows
   where follower_id = tests.id('me') and followee_id = tests.id('private')),
  'approving records when'
);
select is(tests.status(tests.id('fan'), tests.id('private')), null, 'declining removes a request');

select tests.act_as(tests.id('private'));
select public.remove_follower(tests.id('me'));
select tests.act_as_admin();
select is(
  tests.status(tests.id('me'), tests.id('private')), null,
  'removing a follower deletes the follow'
);

-- Profiles
select tests.act_as(tests.id('private'));
select public.update_profile('Private', 'h_private', false, false);
select tests.act_as_admin();
select is(
  tests.status(tests.id('another'), tests.id('private')),
  'accepted',
  'going public approves pending requests'
);

select tests.act_as(tests.id('me'));
select public.follow(tests.id('private'));
select tests.act_as(tests.id('private'));
select public.update_profile('Private', 'h_private', true, false);
select tests.act_as_admin();
select is(
  tests.status(tests.id('me'), tests.id('private')),
  'accepted',
  'going private keeps followers'
);

select tests.act_as(tests.id('me'));
select throws_ok(
  $$select public.update_profile('Me', 'H_PUBLIC', false, false)$$,
  'P0001', 'handle_taken', 'handles are unique ignoring case'
);
select throws_ok(
  $$select public.update_profile('Me', 'x', false, false)$$,
  'P0001', 'invalid_handle', 'handles need 3-20 characters'
);
select throws_ok(
  $$select public.update_profile('Me', 'has space', false, false)$$,
  'P0001', 'invalid_handle', 'handles cannot have spaces'
);
select lives_ok(
  $$select public.update_profile('New Name', 'new.handle_2', false, true)$$,
  'a valid handle saves'
);
select is(
  (select name || ' @' || handle || ' ' || (avatar_updated_at is not null)
   from public.my_profile()),
  'New Name @new.handle_2 true',
  'my_profile returns the new name, handle, and avatar'
);
select public.update_profile('New Name', 'new.handle_2', false, false);
select tests.act_as_admin();
select is(
  (select keys from private.purge_jobs where kind = 'avatar'),
  array['avatars/' || tests.id('me') || '.jpg'],
  'removing the avatar queues its purge'
);

-- Blocking removes follows both ways, and unblocking doesn't restore them
select tests.act_as(tests.id('public'));
select public.follow(tests.id('me'));
select tests.act_as(tests.id('me'));
select public.block(tests.id('public'));
select tests.act_as_admin();
select is(
  (select count(*)::integer from public.follows
   where tests.id('public') in (follower_id, followee_id)
     and tests.id('me') in (follower_id, followee_id)),
  0,
  'blocking removes follows both ways'
);
select tests.act_as(tests.id('public'));
select throws_ok(
  format('select public.follow(%L)', tests.id('me')),
  'P0001', 'cannot_follow', 'a blocked person cannot follow you'
);
select tests.act_as(tests.id('me'));
select public.unblock(tests.id('public'));
select tests.act_as_admin();
select is(
  (select count(*)::integer from public.blocks),
  0,
  'unblocking removes the block'
);
select is(tests.status(tests.id('me'), tests.id('public')), null, 'and follows stay removed');

-- Reports
select tests.rank_as(tests.id('another'), 'reported-place');
select tests.act_as(tests.id('me'));
select lives_ok(
  format(
    'select public.report(%L, ranking_id => %L)', 'spam',
    tests.ranking_of(tests.id('another'), 'reported-place')
  ),
  'you can report a ranking you can see'
);
select throws_ok(
  format('select public.report(%L, user_id => %L)', 'other', tests.id('me')),
  'P0001', 'invalid_report', 'you cannot report yourself'
);
select throws_ok(
  $$select public.report('spam')$$,
  'P0001', 'invalid_report', 'a report needs a target'
);

-- Devices and the inbox clock
select public.register_device('device-1');
select tests.act_as(tests.id('fan'));
select public.register_device('device-1');
select tests.act_as_admin();
select is(
  (select user_id from public.device_tokens where token = 'device-1'),
  tests.id('fan'),
  'a token belongs to whoever registered it last'
);

update public.profiles set activity_seen_at = now() - interval '1 day' where id = tests.id('me');
select tests.act_as(tests.id('me'));
select public.mark_activity_seen();
select tests.act_as_admin();
select ok(
  (select activity_seen_at >= now() from public.profiles where id = tests.id('me')),
  'mark_activity_seen saves the time'
);

select * from finish();
rollback;
