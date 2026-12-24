begin;

create schema if not exists app_private;

create table if not exists app_private.profile_locations (
  user_id uuid primary key references auth.users (id) on delete cascade,
  latitude double precision not null check (latitude between -90 and 90),
  longitude double precision not null check (longitude between -180 and 180),
  updated_at timestamptz not null default now()
);

alter table app_private.profile_locations enable row level security;
revoke all on table app_private.profile_locations from public, anon, authenticated;

create or replace function public.save_my_location(
  p_latitude double precision,
  p_longitude double precision
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  actor_id uuid := auth.uid();
begin
  if actor_id is null then
    raise exception 'Authentication required' using errcode = '28000';
  end if;
  if not exists (
    select 1 from public.profiles where id = actor_id
  ) then
    raise exception 'Complete your profile before enabling location matching'
      using errcode = '23503';
  end if;
  if p_latitude is null or p_latitude not between -90 and 90
      or p_longitude is null or p_longitude not between -180 and 180 then
    raise exception 'Invalid coordinates' using errcode = '22023';
  end if;

  insert into app_private.profile_locations (user_id, latitude, longitude)
  values (actor_id, p_latitude, p_longitude)
  on conflict (user_id) do update
    set latitude = excluded.latitude,
        longitude = excluded.longitude,
        updated_at = now();
end;
$$;

create or replace function public.clear_my_location()
returns void
language sql
security definer
set search_path = ''
as $$
  delete from app_private.profile_locations
  where user_id = (select auth.uid());
$$;

create or replace function public.my_location_matching_enabled()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from app_private.profile_locations
    where user_id = (select auth.uid())
  );
$$;

drop function if exists public.get_my_location_bands();

create function public.get_my_location_bands()
returns table (
  profile_id uuid,
  proximity_band text,
  distance_order integer
)
language sql
stable
security definer
set search_path = ''
as $$
  with distances as (
    select
      target.id,
      6371.0088 * 2 * asin(sqrt(least(1::double precision, greatest(
        0::double precision,
        power(sin(radians(target_location.latitude - viewer_location.latitude) / 2), 2)
        + cos(radians(viewer_location.latitude))
        * cos(radians(target_location.latitude))
        * power(sin(radians(target_location.longitude - viewer_location.longitude) / 2), 2)
      )))) as distance_km
    from public.profiles viewer
    join app_private.profile_locations viewer_location
      on viewer_location.user_id = viewer.id
    join public.profiles target
      on target.id <> viewer.id
    join app_private.profile_locations target_location
      on target_location.user_id = target.id
    where viewer.id = (select auth.uid())
      and target.visible
      and target.city = viewer.city
      and not app_private.is_blocked_between(viewer.id, target.id)
      and (
        target.who_can_see = 'everyone'
        or (
          target.who_can_see = 'same_college'
          and target.college <> ''
          and target.college = viewer.college
        )
        or (
          target.who_can_see = 'women_only'
          and viewer.gender = 'Woman'
        )
      )
  ),
  nearby as (
    select id, distance_km
    from distances
    where distance_km <= 10
  )
  select
    nearby.id,
    case
      when nearby.distance_km <= 2 then 'Within 2 km'
      when nearby.distance_km <= 4 then 'Within 4 km'
      when nearby.distance_km <= 6 then 'Within 6 km'
      when nearby.distance_km <= 8 then 'Within 8 km'
      else 'Within 10 km'
    end,
    row_number() over (order by nearby.distance_km, nearby.id)::integer
  from nearby
  order by nearby.distance_km, nearby.id;
$$;

revoke all on function public.save_my_location(double precision, double precision)
  from public, anon;
revoke all on function public.clear_my_location() from public, anon;
revoke all on function public.my_location_matching_enabled() from public, anon;
revoke all on function public.get_my_location_bands() from public, anon;

grant execute on function public.save_my_location(double precision, double precision)
  to authenticated;
grant execute on function public.clear_my_location() to authenticated;
grant execute on function public.my_location_matching_enabled() to authenticated;
grant execute on function public.get_my_location_bands() to authenticated;

notify pgrst, 'reload schema';

commit;
