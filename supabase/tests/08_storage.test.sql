-- Storage limits and the orphan sweep. The Deno tests cover real uploads; these fake stored files
-- to reach limits that are too big to upload in a test.
begin;
select plan(9);

\ir helpers/setup.psql

-- Storage blocks deleting rows from SQL unless this is set. It only lasts this transaction, which
-- rolls back, so no real files are affected.
set local storage.allow_delete_query = 'true';
delete from storage.objects;
delete from private.purge_jobs;
select tests.add_user('me'), tests.add_user('other');
select tests.rank_as(tests.id('me'), 'place');

-- A fake stored file, owned by a user
create function tests.store(
  bucket text,
  file_name text,
  owner uuid,
  bytes bigint default 300000,
  age interval default '0 seconds'
) returns void
language sql as $$
  insert into storage.objects (bucket_id, name, owner_id, metadata, created_at)
  values (bucket, file_name, owner::text, jsonb_build_object('size', bytes), now() - age)
$$;

select tests.act_as(tests.id('me'));
select is(
  (select row(photos_left, storage_full)::text from public.upload_allowance()),
  '(30,f)',
  'a new person can add 30 photos'
);

select tests.act_as_admin();
select tests.store(
  'ranking-photos',
  tests.ranking_of(tests.id('me'), 'place') || '/' || gen_random_uuid() || '.jpg',
  tests.id('me')
)
from generate_series(1, 7);
select tests.store(
  'ranking-photos',
  tests.ranking_of(tests.id('me'), 'place') || '/' || gen_random_uuid() || '.jpg',
  tests.id('me'),
  age => '25 hours'
)
from generate_series(1, 10);

select tests.act_as(tests.id('me'));
select is(
  (select photos_left from public.upload_allowance()),
  26,
  'files from the past 24 hours count, two per photo'
);
select ok(public.can_upload('ranking-photos'), 'uploads are open below the limits');

select tests.act_as_admin();
select tests.store(
  'ranking-photos',
  tests.ranking_of(tests.id('me'), 'place') || '/' || gen_random_uuid() || '.jpg',
  tests.id('me')
)
from generate_series(1, 53);
select tests.act_as(tests.id('me'));
select ok(not public.can_upload('ranking-photos'), '60 photo files in a day stop more photos');
select ok(public.can_upload('avatars'), 'but not avatar changes');

select tests.act_as(tests.id('other'));
select ok(public.can_upload('ranking-photos'), 'the daily limit is per person');

select tests.act_as_admin();
select tests.store('avatars', tests.id('other') || '.jpg', tests.id('other'), 800 * 1024 * 1024);
select tests.act_as(tests.id('other'));
select is(
  (select storage_full from public.upload_allowance()),
  true,
  'reaching 800 MB in total reports storage as full'
);
select ok(not public.can_upload('avatars'), 'and stops every upload');

-- The sweep queues files older than a day with no photo row
select tests.act_as_admin();
delete from storage.objects;
insert into public.ranking_photos (id, ranking_id, sort_order)
values ('00000000-0000-0000-0000-00000000000a', tests.ranking_of(tests.id('me'), 'place'), 0);
select tests.store(
  'ranking-photos',
  tests.ranking_of(tests.id('me'), 'place') || '/00000000-0000-0000-0000-00000000000a.jpg',
  tests.id('me'),
  age => '2 days'
);
select tests.store(
  'ranking-photos',
  tests.ranking_of(tests.id('me'), 'place') || '/00000000-0000-0000-0000-00000000000a-thumb.jpg',
  tests.id('me'),
  age => '2 days'
);
select tests.store(
  'ranking-photos',
  tests.ranking_of(tests.id('me'), 'place') || '/00000000-0000-0000-0000-00000000000b.jpg',
  tests.id('me'),
  age => '2 days'
);
select tests.store(
  'ranking-photos',
  tests.ranking_of(tests.id('me'), 'place') || '/00000000-0000-0000-0000-00000000000c.jpg',
  tests.id('me')
);
select private.queue_orphan_purges();
select is(
  (select keys from private.purge_jobs),
  array[
    'ranking-photos/' || tests.ranking_of(tests.id('me'), 'place')
      || '/00000000-0000-0000-0000-00000000000b.jpg'
  ],
  'the sweep queues only unattached files older than a day'
);

select * from finish();
rollback;
