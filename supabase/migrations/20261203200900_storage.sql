-- Photos and avatars in Supabase Storage. Both buckets are private and take JPEGs up to 1 MB.
-- The app uploads and signs read URLs itself, and these policies reuse the ranking and profile
-- rules, so a photo is visible exactly when its ranking is. Only the purge function deletes.
--
-- The Free plan never bills, but going over its 1 GB restricts the whole project, so uploads
-- stop below that: at 800 MB in total, and at 60 ranking photo files (30 photos and their
-- thumbnails) per person in any 24 hours. Avatars count toward the total only.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('ranking-photos', 'ranking-photos', false, 1048576, array['image/jpeg']),
  ('avatars', 'avatars', false, 1048576, array['image/jpeg']);

create function private.storage_bytes() returns bigint
language sql stable security definer set search_path = '' as $$
  select coalesce(sum((metadata ->> 'size')::bigint), 0)
  from storage.objects
  where bucket_id in ('ranking-photos', 'avatars')
$$;

create function private.recent_photo_files(user_id uuid) returns integer
language sql stable security definer set search_path = '' as $$
  select count(*)::integer
  from storage.objects
  where bucket_id = 'ranking-photos'
    and owner_id = user_id::text
    and created_at > now() - interval '24 hours'
$$;

-- For the app's UI: photos you can still add today, and whether uploads are paused for everyone.
-- The policies below enforce the same limits.
create function public.upload_allowance()
returns table (photos_left integer, storage_full boolean)
language sql stable security definer set search_path = '' as $$
  select
    greatest(0, (60 - private.recent_photo_files((select auth.uid()))) / 2),
    private.storage_bytes() >= 800 * 1024 * 1024
$$;

-- Whether the caller, who must not be deleted, can upload to the bucket now
create function public.can_upload(bucket text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
      select 1 from public.profiles where id = (select auth.uid()) and deleted_at is null
    )
    and private.storage_bytes() < 800 * 1024 * 1024
    and (bucket <> 'ranking-photos' or private.recent_photo_files((select auth.uid())) < 60)
$$;

grant execute on function public.upload_allowance() to authenticated;
grant execute on function public.can_upload(text) to authenticated;

-- <ranking_id>/<photo_id>.jpg or <ranking_id>/<photo_id>-thumb.jpg, into your own ranking
create policy "Owners upload photos to their rankings" on storage.objects
for insert to authenticated with check (
  bucket_id = 'ranking-photos'
  and name ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}(-thumb)?\.jpg$'
  and exists (
    select 1 from public.rankings r
    where r.id::text = (storage.foldername(objects.name))[1] and r.user_id = (select auth.uid())
  )
  and public.can_upload(bucket_id)
);

-- Rankings' own RLS applies can_see
create policy "Photos are visible with their ranking" on storage.objects
for select to authenticated using (
  bucket_id = 'ranking-photos'
  and exists (
    select 1 from public.rankings r where r.id::text = (storage.foldername(objects.name))[1]
  )
);

-- <user_id>.jpg, which you can replace
create policy "Users upload their avatar" on storage.objects
for insert to authenticated with check (
  bucket_id = 'avatars'
  and name = (select auth.uid())::text || '.jpg'
  and public.can_upload(bucket_id)
);

create policy "Users replace their avatar" on storage.objects
for update to authenticated
using (bucket_id = 'avatars' and name = (select auth.uid())::text || '.jpg')
with check (bucket_id = 'avatars' and name = (select auth.uid())::text || '.jpg');

-- Profiles' own RLS hides deleted and blocked accounts. objects.name is the file, not the
-- profile's name column.
create policy "Avatars are visible with their profile" on storage.objects
for select to authenticated using (
  bucket_id = 'avatars'
  and exists (select 1 from public.profiles p where p.id::text || '.jpg' = objects.name)
);

-- Daily: photos uploaded more than a day ago but never attached by update_details, for example
-- because the app lost its connection, are queued for the purge function
create function private.queue_orphan_purges() returns void
language sql security definer set search_path = '' as $$
  insert into private.purge_jobs (kind, keys)
  select 'photo', array_agg('ranking-photos/' || o.name)
  from storage.objects o
  where o.bucket_id = 'ranking-photos'
    and o.created_at < now() - interval '1 day'
    and not exists (
      select 1 from public.ranking_photos p
      where p.id::text = substring(o.name from '/([0-9a-f-]{36})')
    )
  having count(*) > 0
$$;

select cron.schedule('sweep-orphan-photos', '17 3 * * *', 'select private.queue_orphan_purges()');
