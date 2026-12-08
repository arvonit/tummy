-- Profiles, follows, blocks, reports, devices, and account deletion. The RPCs mirror UserStore,
-- ModerationStore, and AuthStore in app/Tummy/Stores.

-- Every new auth user gets a profile, with a placeholder handle they can change
create function private.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, name, handle)
  values (
    new.id,
    left(coalesce(new.raw_user_meta_data ->> 'full_name', ''), 50),
    'user_' || left(replace(new.id::text, '-', ''), 12)
  );
  return new;
end;
$$;

create trigger on_auth_user_created after insert on auth.users
for each row execute function private.handle_new_user();

-- Your own profile, including the fields other people can't read
create function public.my_profile()
returns table (
  id uuid,
  name text,
  handle text,
  is_private boolean,
  avatar_updated_at timestamptz,
  activity_seen_at timestamptz,
  created_at timestamptz
)
language sql stable security definer set search_path = '' as $$
  select id, name, handle, is_private, avatar_updated_at, activity_seen_at, created_at
  from public.profiles
  where id = private.caller()
$$;

-- Follows, or asks to if their account is private
create function public.follow(user_id uuid) returns public.follow_status
language plpgsql security definer set search_path = '' as $$
declare
  me uuid := private.caller();
  followee public.profiles;
  result public.follow_status;
begin
  select * into followee from public.profiles p
  where p.id = follow.user_id and p.deleted_at is null;
  if followee.id is null or followee.id = me or public.is_blocked(me, followee.id) then
    raise exception 'cannot_follow' using errcode = 'P0001';
  end if;

  insert into public.follows (follower_id, followee_id, status)
  values (
    me,
    followee.id,
    (case when followee.is_private then 'pending' else 'accepted' end)::public.follow_status
  )
  on conflict (follower_id, followee_id) do nothing;

  select status into result from public.follows
  where follower_id = me and followee_id = followee.id;
  return result;
end;
$$;

-- Unfollows, or cancels a pending request
create function public.unfollow(user_id uuid) returns void
language sql security definer set search_path = '' as $$
  delete from public.follows
  where follower_id = private.caller() and followee_id = unfollow.user_id
$$;

create function public.approve_request(user_id uuid) returns void
language sql security definer set search_path = '' as $$
  update public.follows
  set status = 'accepted', accepted_at = now()
  where follower_id = approve_request.user_id
    and followee_id = private.caller()
    and status = 'pending'
$$;

create function public.decline_request(user_id uuid) returns void
language sql security definer set search_path = '' as $$
  delete from public.follows
  where follower_id = decline_request.user_id
    and followee_id = private.caller()
    and status = 'pending'
$$;

create function public.remove_follower(user_id uuid) returns void
language sql security definer set search_path = '' as $$
  delete from public.follows
  where follower_id = remove_follower.user_id and followee_id = private.caller()
$$;

-- Removes follows in both directions, including requests
create function public.block(user_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  me uuid := private.caller();
begin
  if user_id = me or not exists (select 1 from public.profiles p where p.id = block.user_id) then
    raise exception 'cannot_block' using errcode = 'P0001';
  end if;
  delete from public.follows
  where (follower_id = me and followee_id = block.user_id)
     or (follower_id = block.user_id and followee_id = me);
  insert into public.blocks (blocker_id, blocked_id) values (me, block.user_id)
  on conflict do nothing;
end;
$$;

-- Follows stay removed
create function public.unblock(user_id uuid) returns void
language sql security definer set search_path = '' as $$
  delete from public.blocks where blocker_id = private.caller() and blocked_id = unblock.user_id
$$;

-- Handles follow User.isValidHandle and are unique ignoring case. Going public approves every
-- pending request. has_avatar false removes the avatar; true marks a new upload.
create function public.update_profile(
  name text,
  handle text,
  is_private boolean,
  has_avatar boolean
) returns void
language plpgsql security definer set search_path = '' as $$
declare
  me uuid := private.caller();
  had_avatar boolean;
begin
  if handle is null or handle !~ '^[A-Za-z0-9_.]{3,20}$' then
    raise exception 'invalid_handle' using errcode = 'P0001';
  end if;
  if exists (
    select 1 from public.profiles p
    where lower(p.handle) = lower(update_profile.handle) and p.id <> me
  ) then
    raise exception 'handle_taken' using errcode = 'P0001';
  end if;

  select avatar_updated_at is not null into had_avatar from public.profiles where id = me;

  update public.profiles p
  set name = left(coalesce(update_profile.name, ''), 50),
      handle = update_profile.handle,
      is_private = update_profile.is_private,
      avatar_updated_at = case when has_avatar then now() end
  where p.id = me;

  if had_avatar and not has_avatar then
    insert into private.purge_jobs (kind, keys)
    values ('avatar', array['avatars/' || me || '.jpg']);
  end if;

  if not update_profile.is_private then
    update public.follows
    set status = 'accepted', accepted_at = now()
    where followee_id = me and status = 'pending';
  end if;
end;
$$;

create function public.mark_activity_seen() returns void
language sql security definer set search_path = '' as $$
  update public.profiles set activity_seen_at = now() where id = private.caller()
$$;

-- Reports one ranking you can see, or one other person
create function public.report(
  reason public.report_reason,
  ranking_id uuid default null,
  user_id uuid default null
) returns void
language plpgsql security definer set search_path = '' as $$
declare
  me uuid := private.caller();
begin
  if num_nonnulls(ranking_id, user_id) <> 1
    or (ranking_id is not null and not exists (
      select 1 from public.rankings r
      where r.id = report.ranking_id and public.can_see(me, r.user_id)
    ))
    or (user_id is not null and (user_id = me or not exists (
      select 1 from public.profiles p where p.id = report.user_id
    )))
  then
    raise exception 'invalid_report' using errcode = 'P0001';
  end if;

  insert into public.reports (reporter_id, ranking_id, reported_user_id, reason)
  values (me, report.ranking_id, report.user_id, report.reason);
end;
$$;

-- Plan 08's push seam
create function public.register_device(token text) returns void
language sql security definer set search_path = '' as $$
  insert into public.device_tokens (token, user_id) values (register_device.token, private.caller())
  on conflict (token) do update set user_id = excluded.user_id, updated_at = now()
$$;

-- Hides the account at once and queues a purge of its photos, avatar, and auth user. The purge
-- deletes the auth user last, which cascades every row.
create function public.delete_account() returns void
language plpgsql security definer set search_path = '' as $$
declare
  me uuid := private.caller();
begin
  update public.profiles set deleted_at = now() where id = me;
  delete from public.device_tokens where user_id = me;
  insert into private.purge_jobs (kind, user_id, keys, prefixes)
  values (
    'account',
    me,
    array['avatars/' || me || '.jpg'],
    coalesce(
      (select array_agg('ranking-photos/' || id || '/') from public.rankings where user_id = me),
      '{}'
    )
  );
end;
$$;

grant execute on function public.my_profile() to authenticated;
grant execute on function public.follow(uuid) to authenticated;
grant execute on function public.unfollow(uuid) to authenticated;
grant execute on function public.approve_request(uuid) to authenticated;
grant execute on function public.decline_request(uuid) to authenticated;
grant execute on function public.remove_follower(uuid) to authenticated;
grant execute on function public.block(uuid) to authenticated;
grant execute on function public.unblock(uuid) to authenticated;
grant execute on function public.update_profile(text, text, boolean, boolean) to authenticated;
grant execute on function public.mark_activity_seen() to authenticated;
grant execute on function public.report(public.report_reason, uuid, uuid) to authenticated;
grant execute on function public.register_device(text) to authenticated;
grant execute on function public.delete_account() to authenticated;
