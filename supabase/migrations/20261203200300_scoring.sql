-- A port of app/Tummy/Scoring/ScoreCurve.swift. Scores are derived from rank, never stored.
-- app/TummyTests/Fixtures/score_vectors.json pins both versions to the same numbers.
create function public.normal_cdf(x double precision) returns double precision
language sql immutable parallel safe set search_path = '' as $$
  select 0.5 * erfc(-x / sqrt(2::double precision))
$$;

-- Peter Acklam's rational approximation, relative error under 1.2e-9
create function public.inverse_normal_cdf(p double precision) returns double precision
language plpgsql immutable parallel safe set search_path = '' as $$
declare
  a double precision[] := array[-3.969683028665376e+01, 2.209460984245205e+02,
    -2.759285104469687e+02, 1.383577518672690e+02, -3.066479806614716e+01, 2.506628277459239e+00];
  b double precision[] := array[-5.447609879822406e+01, 1.615858368580409e+02,
    -1.556989798598866e+02, 6.680131188771972e+01, -1.328068155288572e+01];
  c double precision[] := array[-7.784894002430293e-03, -3.223964580411365e-01,
    -2.400758277161838e+00, -2.549732539343734e+00, 4.374664141464968e+00, 2.938163982698783e+00];
  d double precision[] := array[7.784695709041462e-03, 3.224671290700398e-01,
    2.445134137142996e+00, 3.754408661907416e+00];
  tail_cutoff constant double precision := 0.02425;
  q double precision;
  r double precision;
begin
  if p <= 0 or p >= 1 then
    raise exception 'p must be in (0, 1)';
  end if;

  if p < tail_cutoff or p > 1 - tail_cutoff then
    q := sqrt(-2 * ln(case when p < tail_cutoff then p else 1 - p end));
    r := (((((c[1] * q + c[2]) * q + c[3]) * q + c[4]) * q + c[5]) * q + c[6])
      / ((((d[1] * q + d[2]) * q + d[3]) * q + d[4]) * q + 1);
    return case when p < tail_cutoff then r else -r end;
  end if;

  q := p - 0.5;
  r := q * q;
  return (((((a[1] * r + a[2]) * r + a[3]) * r + a[4]) * r + a[5]) * r + a[6]) * q
    / (((((b[1] * r + b[2]) * r + b[3]) * r + b[4]) * r + b[5]) * r + 1);
end;
$$;

-- Score for the place at at_position (0 = worst) in a bucket holding list_size places
create function public.score_curve(at_position integer, list_size integer, bucket public.bucket)
returns double precision
language plpgsql immutable parallel safe set search_path = '' as $$
declare
  lower_bound double precision := case bucket when 'like' then 6.5 when 'fine' then 4 else 0 end;
  upper_bound double precision := case bucket when 'like' then 10 when 'fine' then 6.5 else 4 end;
  mean double precision := (lower_bound + upper_bound) / 2;
  -- range / 4 puts the bucket edges at ±2σ
  sd double precision := (upper_bound - lower_bound) / 4;
  -- Hazen plotting position keeps the percentile strictly between 0 and 1
  percentile double precision := (at_position + 0.5) / list_size;
  lower_cdf double precision := public.normal_cdf((lower_bound - mean) / sd);
  upper_cdf double precision := public.normal_cdf((upper_bound - mean) / sd);
begin
  return mean + sd * public.inverse_normal_cdf(lower_cdf + percentile * (upper_cdf - lower_cdf));
end;
$$;

-- A ranking's score. The bucket size counts every ranking in it, whatever the caller can see.
create function public.ranking_score(
  user_id uuid,
  category public.place_category,
  bucket public.bucket,
  at_position integer
) returns double precision
language sql stable security definer set search_path = '' as $$
  select public.score_curve(
    at_position,
    (
      select count(*)::integer from public.rankings r
      where r.user_id = ranking_score.user_id
        and r.category = ranking_score.category
        and r.bucket = ranking_score.bucket
    ),
    bucket
  )
$$;

-- The average score from every account that isn't deleted, once 3 or more people ranked it
create function public.community_score(restaurant_id uuid)
returns table (score double precision, count integer)
language sql stable security definer set search_path = '' as $$
  select
    case when count(*) >= 3
      then avg(public.ranking_score(r.user_id, r.category, r.bucket, r.position))
    end,
    count(*)::integer
  from public.rankings r
  join public.profiles p on p.id = r.user_id and p.deleted_at is null
  where r.restaurant_id = community_score.restaurant_id
$$;

-- Your score, your friends' average, and the community's, for the Place screen. Friends are
-- people you follow who you can see, leaving out rankings you reported.
create function public.place_scores(apple_place_id text)
returns table (
  restaurant_id uuid,
  my_ranking_id uuid,
  my_score double precision,
  friends_score double precision,
  friends_count integer,
  community_score double precision,
  community_count integer
)
language sql stable set search_path = '' as $$
  with place as (
    select id from public.restaurants where apple_place_id = place_scores.apple_place_id
  ),
  friend_scores as (
    select public.ranking_score(r.user_id, r.category, r.bucket, r.position) as score
    from public.rankings r
    join public.follows f
      on f.followee_id = r.user_id
     and f.follower_id = (select auth.uid())
     and f.status = 'accepted'
    where r.restaurant_id = (select id from place)
      and not exists (
        select 1 from public.reports rp
        where rp.reporter_id = (select auth.uid()) and rp.ranking_id = r.id
      )
  )
  select
    place.id,
    mine.id,
    case when mine.id is not null
      then public.ranking_score(mine.user_id, mine.category, mine.bucket, mine.position)
    end,
    (select avg(score) from friend_scores),
    (select count(*)::integer from friend_scores),
    community.score,
    community.count
  from place
  left join public.rankings mine
    on mine.restaurant_id = place.id and mine.user_id = (select auth.uid())
  cross join lateral public.community_score(place.id) community
$$;

grant execute on function public.normal_cdf(double precision) to authenticated;
grant execute on function public.inverse_normal_cdf(double precision) to authenticated;
grant execute on function public.score_curve(integer, integer, public.bucket) to authenticated;
grant execute on function public.ranking_score(uuid, public.place_category, public.bucket, integer)
  to authenticated;
grant execute on function public.community_score(uuid) to authenticated;
grant execute on function public.place_scores(text) to authenticated;
