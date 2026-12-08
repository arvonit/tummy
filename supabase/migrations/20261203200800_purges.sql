-- Storage cleanup. Triggers queue a job when a ranking or photo goes away, and delete_account
-- queues one for the whole account. Every 5 minutes pg_cron asks the purge Edge Function to work
-- the queue, using the URL and secret in Vault. Failed jobs retry with backoff.

-- The owner's account deletion purges everything at once, so per-ranking jobs skip it
create function private.purge_on_ranking_delete() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if exists (select 1 from public.profiles where id = old.user_id and deleted_at is null) then
    insert into private.purge_jobs (kind, prefixes)
    values ('ranking', array['ranking-photos/' || old.id || '/']);
  end if;
  return null;
end;
$$;

create trigger purge_on_ranking_delete after delete on public.rankings
for each row execute function private.purge_on_ranking_delete();

-- A deleted ranking's photos are covered by its prefix, so only removed photos queue keys
create function private.purge_on_photo_delete() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if exists (
    select 1 from public.rankings r
    join public.profiles p on p.id = r.user_id and p.deleted_at is null
    where r.id = old.ranking_id
  ) then
    insert into private.purge_jobs (kind, keys)
    values ('photo', array[
      'ranking-photos/' || old.ranking_id || '/' || old.id || '.jpg',
      'ranking-photos/' || old.ranking_id || '/' || old.id || '-thumb.jpg'
    ]);
  end if;
  return null;
end;
$$;

create trigger purge_on_photo_delete after delete on public.ranking_photos
for each row execute function private.purge_on_photo_delete();

-- Leases up to job_limit due jobs for 5 minutes
create function private.claim_purges(job_limit integer)
returns setof private.purge_jobs
language sql security definer set search_path = '' as $$
  update private.purge_jobs j
  set leased_until = now() + interval '5 minutes', attempts = j.attempts + 1
  where j.id in (
    select id from private.purge_jobs
    where run_after <= now() and (leased_until is null or leased_until < now())
    order by id
    limit job_limit
    for update skip locked
  )
  returning j.*
$$;

create function private.complete_purge(job_id bigint) returns void
language sql security definer set search_path = '' as $$
  delete from private.purge_jobs where id = job_id
$$;

-- Backs off 2, 4, 8... minutes, up to a day
create function private.fail_purge(job_id bigint, error text) returns void
language sql security definer set search_path = '' as $$
  update private.purge_jobs
  set leased_until = null,
      last_error = left(error, 1000),
      run_after = now() + least(interval '1 minute' * power(2, attempts), interval '1 day')
  where id = job_id
$$;

-- The purge function calls these over RPC with the service role. Nobody else can.
create function public.purge_claim(job_limit integer default 20)
returns setof private.purge_jobs
language sql security definer set search_path = '' as $$
  select * from private.claim_purges(job_limit)
$$;

create function public.purge_complete(job_id bigint) returns void
language sql security definer set search_path = '' as $$
  select private.complete_purge(job_id)
$$;

create function public.purge_fail(job_id bigint, error text) returns void
language sql security definer set search_path = '' as $$
  select private.fail_purge(job_id, error)
$$;

grant execute on function public.purge_claim(integer) to service_role;
grant execute on function public.purge_complete(bigint) to service_role;
grant execute on function public.purge_fail(bigint, text) to service_role;
grant usage on schema private to service_role;

-- Calls the purge function only when jobs are due and Vault has its URL and secret
create function private.run_purges() returns bigint
language plpgsql security definer set search_path = '' as $$
declare
  url text := (select decrypted_secret from vault.decrypted_secrets where name = 'purge_url');
  secret text := (select decrypted_secret from vault.decrypted_secrets where name = 'purge_secret');
begin
  if url is null or secret is null or not exists (
    select 1 from private.purge_jobs
    where run_after <= now() and (leased_until is null or leased_until < now())
  ) then
    return null;
  end if;

  return net.http_post(
    url := url,
    headers := jsonb_build_object('content-type', 'application/json', 'x-purge-secret', secret),
    body := '{}'::jsonb,
    timeout_milliseconds := 30000
  );
end;
$$;

select cron.schedule('purge-storage', '*/5 * * * *', 'select private.run_purges()');
