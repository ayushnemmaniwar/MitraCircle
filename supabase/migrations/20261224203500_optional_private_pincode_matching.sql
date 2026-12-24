begin;

create schema if not exists app_private;
grant usage on schema app_private to authenticated;

create table if not exists app_private.profile_postal_areas (
  user_id uuid primary key references auth.users (id) on delete cascade,
  pincode text not null
    check (pincode ~ '^[1-9][0-9]{5}$')
);

alter table app_private.profile_postal_areas enable row level security;
revoke all on table app_private.profile_postal_areas
  from public, anon, authenticated;
create index if not exists idx_profile_postal_areas_pincode
  on app_private.profile_postal_areas (pincode);

create or replace function public.save_my_pincode(p_pincode text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  actor_id uuid := auth.uid();
  normalized_pincode text := nullif(btrim(coalesce(p_pincode, '')), '');
begin
  if actor_id is null then
    raise exception 'Authentication required' using errcode = '28000';
  end if;
  if not exists (
    select 1 from public.profiles where id = actor_id
  ) then
    raise exception 'Complete your profile before saving a pincode'
      using errcode = '23503';
  end if;
  if normalized_pincode is null then
    delete from app_private.profile_postal_areas
    where user_id = actor_id;
    return;
  end if;
  if normalized_pincode !~ '^[1-9][0-9]{5}$' then
    raise exception 'Pincode must contain 6 digits' using errcode = '22023';
  end if;

  insert into app_private.profile_postal_areas (user_id, pincode)
  values (actor_id, normalized_pincode)
  on conflict (user_id) do update
    set pincode = excluded.pincode;
end;
$$;

create or replace function public.get_my_pincode()
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select pincode
  from app_private.profile_postal_areas
  where user_id = (select auth.uid());
$$;

create or replace function public.get_my_postal_area_matches()
returns table (profile_id uuid)
language sql
stable
security definer
set search_path = ''
as $$
  select target.id
  from app_private.profile_postal_areas viewer_postal
  join public.profiles viewer
    on viewer.id = viewer_postal.user_id
  join app_private.profile_postal_areas target_postal
    on target_postal.pincode = viewer_postal.pincode
  join public.profiles target
    on target.id = target_postal.user_id
  where viewer.id = (select auth.uid())
    and target.id <> viewer.id
    and lower(btrim(target.city)) = lower(btrim(viewer.city))
    and target.visible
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
    );
$$;

revoke all on function public.save_my_pincode(text) from public, anon;
revoke all on function public.get_my_pincode() from public, anon;
revoke all on function public.get_my_postal_area_matches() from public, anon;

grant execute on function public.save_my_pincode(text) to authenticated;
grant execute on function public.get_my_pincode() to authenticated;
grant execute on function public.get_my_postal_area_matches() to authenticated;

notify pgrst, 'reload schema';

commit;
