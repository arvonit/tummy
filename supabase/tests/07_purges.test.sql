-- The Storage purge queue: what gets queued, leases, backoff, and the cron guard
begin;
select plan(14);

\ir helpers/setup.psql

delete from private.purge_jobs;
select tests.add_user('me'), tests.add_user('viewer');
select tests.rank_as(tests.id('me'), 'one'), tests.rank_as(tests.id('me'), 'two', 1);
insert into public.ranking_photos (id, ranking_id, sort_order)
values (gen_random_uuid(), tests.ranking_of(tests.id('me'), 'one'), 0);

select tests.act_as(tests.id('me'));
select public.delete_account();
select tests.act_as_admin();

select is(
  (select count(*)::integer from private.purge_jobs),
  1,
  'deleting an account queues one job'
);
select ok(
  (select user_id = tests.id('me')
    and keys = array['avatars/' || tests.id('me') || '.jpg']
    and prefixes @> array[
      'ranking-photos/' || tests.ranking_of(tests.id('me'), 'one') || '/',
      'ranking-photos/' || tests.ranking_of(tests.id('me'), 'two') || '/'
    ]
    and cardinality(prefixes) = 2
   from private.purge_jobs where kind = 'account'),
  'the job has every ranking prefix, the avatar, and the user'
);

select tests.act_as(tests.id('viewer'));
select is(
  (select count(*)::integer from public.profiles where id = tests.id('me')),
  0,
  'the account is hidden at once'
);
select throws_ok(
  $$select tests.rank('three')$$,
  '28000', 'account_deleted', 'and it can do nothing more'
) from (select tests.act_as(tests.id('me'))) as acting;

-- Deleting the auth user cascades every row without queueing more jobs
select tests.act_as_admin();
delete from auth.users where id = tests.id('me');
select is(
  (select count(*)::integer from public.rankings where user_id = tests.id('me')),
  0,
  'deleting the auth user cascades the rankings'
);
select is((select count(*)::integer from private.purge_jobs), 1, 'and queues nothing more');

-- Leases and backoff
insert into private.purge_jobs (kind, keys)
values ('photo', array['a.jpg']), ('photo', array['b.jpg']);
select is(
  (select count(*)::integer from private.claim_purges(10)),
  3,
  'claiming leases every due job'
);
select is(
  (select count(*)::integer from private.claim_purges(10)), 0, 'leased jobs are not claimed twice'
);
select ok(
  (select bool_and(attempts = 1 and leased_until > now()) from private.purge_jobs),
  'a claim counts an attempt'
);

select private.fail_purge(id, 'Storage is down')
from private.purge_jobs where keys = array['a.jpg'];
select ok(
  (select leased_until is null and last_error = 'Storage is down'
    and run_after between now() + interval '119 seconds' and now() + interval '121 seconds'
   from private.purge_jobs where keys = array['a.jpg']),
  'a failure records the error and backs off'
);
update private.purge_jobs set attempts = 20 where keys = array['a.jpg'];
select private.fail_purge(id, 'still down') from private.purge_jobs where keys = array['a.jpg'];
select ok(
  (select run_after <= now() + interval '1 day' from private.purge_jobs
   where keys = array['a.jpg']),
  'backoff stops at a day'
);

select private.complete_purge(id) from private.purge_jobs where keys = array['b.jpg'];
select is(
  (select count(*)::integer from private.purge_jobs where keys = array['b.jpg']),
  0,
  'a finished job is removed'
);

-- The cron job calls the function only when work is due and Vault has its secrets
delete from private.purge_jobs;
select is(private.run_purges(), null, 'no due jobs means no call');
insert into private.purge_jobs (kind, keys) values ('photo', array['c.jpg']);
select ok(
  private.run_purges() is not null
    = exists (select 1 from vault.decrypted_secrets where name in ('purge_url', 'purge_secret')),
  'due jobs call the function when Vault has its URL and secret'
);

select * from finish();
rollback;
