begin;

alter table public.profiles
  add column if not exists previous_companies text[] not null default '{}';

update public.profiles
set previous_companies = array[btrim(previous_company)]
where cardinality(previous_companies) = 0
  and btrim(previous_company) <> '';

create or replace view public.public_profiles
with (security_invoker = true) as
select
  p.id,
  p.name,
  case when p.id = (select auth.uid()) then p.email else '' end as email,
  p.age,
  p.gender,
  p.bio,
  p.city,
  p.locality,
  p.hometown,
  p.school,
  p.college,
  p.graduation_year,
  case
    when p.id = (select auth.uid())
      or not p.hide_company_until_connected
      or app_private.are_connected((select auth.uid()), p.id)
    then p.company
    else ''
  end as company,
  case
    when p.id = (select auth.uid())
      or not p.hide_company_until_connected
      or app_private.are_connected((select auth.uid()), p.id)
    then p.previous_company
    else ''
  end as previous_company,
  p.profession,
  p.languages,
  p.interests,
  p.avatar_url,
  p.visible,
  p.who_can_see,
  p.hide_company_until_connected,
  p.verified,
  p.verified_by,
  p.discovery_range,
  p.joined_at,
  case
    when p.id = (select auth.uid())
      or not p.hide_company_until_connected
      or app_private.are_connected((select auth.uid()), p.id)
    then p.previous_companies
    else '{}'::text[]
  end as previous_companies
from public.profiles p;

revoke all on public.public_profiles from anon;
grant select on public.public_profiles to authenticated;

commit;
