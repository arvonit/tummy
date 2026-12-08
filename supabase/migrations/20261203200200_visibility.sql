-- One visibility rule behind every policy, mirroring AppContext.canSee: you see yourself, and
-- anyone else who isn't deleted, isn't blocked either way, and is public or followed by you.
create function public.is_blocked(first uuid, second uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.blocks
    where (blocker_id = first and blocked_id = second)
       or (blocker_id = second and blocked_id = first)
  )
$$;

create function public.can_see(viewer uuid, owner uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.profiles p
    where p.id = owner
      and p.deleted_at is null
      and (
        owner = viewer
        or (
          not public.is_blocked(viewer, owner)
          and (
            not p.is_private
            or exists (
              select 1 from public.follows f
              where f.follower_id = viewer and f.followee_id = owner and f.status = 'accepted'
            )
          )
        )
      )
  )
$$;

-- The signed-in caller, rejecting deleted accounts. Every RPC starts here.
create function private.caller() returns uuid
language plpgsql stable security definer set search_path = '' as $$
declare
  me uuid := auth.uid();
begin
  if me is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if not exists (select 1 from public.profiles where id = me and deleted_at is null) then
    raise exception 'account_deleted' using errcode = '28000';
  end if;
  return me;
end;
$$;

grant execute on function public.is_blocked(uuid, uuid) to authenticated;
grant execute on function public.can_see(uuid, uuid) to authenticated;

alter table public.profiles enable row level security;
alter table public.follows enable row level security;
alter table public.blocks enable row level security;
alter table public.restaurants enable row level security;
alter table public.rankings enable row level security;
alter table public.ranking_photos enable row level security;
alter table public.bookmarks enable row level security;
alter table public.reports enable row level security;
alter table public.inbox_items enable row level security;
alter table public.device_tokens enable row level security;

-- Private accounts still show their name and handle, so people can ask to follow them
create policy "Profiles are visible unless deleted or blocked" on public.profiles
for select to authenticated using (
  deleted_at is null
  and (id = (select auth.uid()) or not public.is_blocked((select auth.uid()), id))
);

-- Requests are visible only to the two people. Accepted follows are visible when you can see
-- both people, so a private account's lists stay private.
create policy "Follows are visible to their people or when both are visible" on public.follows
for select to authenticated using (
  follower_id = (select auth.uid())
  or followee_id = (select auth.uid())
  or (
    status = 'accepted'
    and public.can_see((select auth.uid()), follower_id)
    and public.can_see((select auth.uid()), followee_id)
  )
);

create policy "Only the blocker sees a block" on public.blocks
for select to authenticated using (blocker_id = (select auth.uid()));

create policy "Restaurants are visible to everyone signed in" on public.restaurants
for select to authenticated using (true);

create policy "Rankings follow can_see" on public.rankings
for select to authenticated using (public.can_see((select auth.uid()), user_id));

create policy "Photos follow their ranking" on public.ranking_photos
for select to authenticated using (
  exists (select 1 from public.rankings r where r.id = ranking_id)
);

create policy "Bookmarks follow can_see" on public.bookmarks
for select to authenticated using (public.can_see((select auth.uid()), user_id));

create policy "Reporters see their own reports" on public.reports
for select to authenticated using (reporter_id = (select auth.uid()));

create policy "Recipients see their inbox" on public.inbox_items
for select to authenticated using (recipient_id = (select auth.uid()));

create policy "Owners see their device tokens" on public.device_tokens
for select to authenticated using (user_id = (select auth.uid()));

-- Reads only. Every write goes through an RPC.
grant select (id, name, handle, is_private, avatar_updated_at, created_at)
  on public.profiles to authenticated;
grant select on public.follows, public.blocks, public.restaurants, public.rankings,
  public.ranking_photos, public.bookmarks, public.reports, public.inbox_items,
  public.device_tokens to authenticated;
