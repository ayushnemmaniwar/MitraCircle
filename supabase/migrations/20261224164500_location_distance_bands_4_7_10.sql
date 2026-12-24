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
      when nearby.distance_km <= 4 then 'Within 4 km'
      when nearby.distance_km <= 7 then 'Within 7 km'
      else 'Within 10 km'
    end,
    row_number() over (order by nearby.distance_km, nearby.id)::integer
  from nearby
  order by nearby.distance_km, nearby.id;
$$;

revoke all on function public.get_my_location_bands() from public, anon;
grant execute on function public.get_my_location_bands() to authenticated;
