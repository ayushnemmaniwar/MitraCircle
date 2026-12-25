-- MitraCircle — Supabase Postgres Schema, Triggers, Views, Storage & RLS
-- Deployed via Supabase migrations: initial_mitracircle_schema + add_messages_sender_index.
-- Implements ADRs 0001–0007: data minimization, coarse area matching, server-verified
-- email badges, 3 req/day cap, audience privacy, blocking, and connected-only chat.

create extension if not exists pgcrypto;

-- Private schema for SECURITY DEFINER helpers & trigger functions (not exposed via Data API)
create schema if not exists app_private;
revoke all on schema app_private from public, anon;
grant usage on schema app_private to authenticated;

-- 1. PROFILES (no exact home address, current PG address, religion, or km distance)
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  name text not null check (char_length(trim(name)) >= 2),
  email text not null unique,
  age int check (age is null or (age >= 18 and age <= 100)),
  gender text not null default '',
  bio text not null default '' check (char_length(bio) <= 400),
  city text not null,
  locality text not null default '',
  hometown text not null default '',
  school text not null default '',
  college text not null default '',
  graduation_year text not null default '',
  company text not null default '',
  previous_company text not null default '',
  previous_companies text[] not null default '{}',
  profession text not null default '',
  languages text[] not null default '{}',
  interests text[] not null default '{}',
  avatar_url text not null default '',
  visible boolean not null default true,
  who_can_see text not null default 'everyone'
    check (who_can_see in ('everyone', 'same_college', 'women_only')),
  hide_company_until_connected boolean not null default false,
  verified boolean not null default false,
  verified_by text not null default ''
    check (verified_by in ('', 'College email', 'Work email')),
  discovery_range text not null default 'Nearby'
    check (discovery_range in ('Same area', 'Nearby', 'Whole city')),
  joined_at timestamptz not null default now()
);

create index idx_profiles_city_locality on public.profiles (city, locality);
create index idx_profiles_college on public.profiles (college);
create index idx_profiles_company on public.profiles (company);
create index idx_profiles_hometown on public.profiles (hometown);
create index idx_profiles_languages on public.profiles using gin (languages);
create index idx_profiles_interests on public.profiles using gin (interests);

-- Server-side verification badge trigger (prevents clients from spoofing verified = true)
create or replace function app_private.compute_profile_verification()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  confirmed_email text;
  confirmed_at timestamptz;
  domain text;
  personal_domains text[] := array[
    'gmail.com', 'yahoo.com', 'outlook.com', 'hotmail.com',
    'icloud.com', 'example.com', 'proton.me'
  ];
begin
  select u.email, u.email_confirmed_at
    into confirmed_email, confirmed_at
    from auth.users u
   where u.id = new.id;

  if confirmed_email is null then
    new.verified := false;
    new.verified_by := '';
    return new;
  end if;

  new.email := lower(confirmed_email);
  domain := split_part(new.email, '@', 2);

  if confirmed_at is not null and domain <> '' and not (domain = any(personal_domains)) then
    new.verified := true;
    if domain like '%.edu' or domain like '%.ac.in' or domain like '%alumni%' then
      new.verified_by := 'College email';
    else
      new.verified_by := 'Work email';
    end if;
  else
    new.verified := false;
    new.verified_by := '';
  end if;

  return new;
end;
$$;

create trigger trg_compute_profile_verification
  before insert or update on public.profiles
  for each row execute function app_private.compute_profile_verification();

-- 2. BLOCKS
create table public.blocks (
  blocker_id uuid not null references public.profiles (id) on delete cascade,
  blocked_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  check (blocker_id <> blocked_id)
);

create index idx_blocks_blocked_id on public.blocks (blocked_id);

-- 3. CONNECTION REQUESTS (requires intro note; unique pending pair constraint)
create table public.connection_requests (
  id uuid primary key default gen_random_uuid(),
  from_id uuid not null references public.profiles (id) on delete cascade,
  to_id uuid not null references public.profiles (id) on delete cascade,
  status text not null default 'pending'
    check (status in ('pending', 'accepted', 'rejected', 'cancelled')),
  note text not null check (char_length(trim(note)) >= 8 and char_length(note) <= 200),
  created_at timestamptz not null default now(),
  check (from_id <> to_id)
);

create unique index idx_unique_pending_pair
  on public.connection_requests (least(from_id, to_id), greatest(from_id, to_id))
  where status = 'pending';

create index idx_requests_from_created on public.connection_requests (from_id, created_at desc);
create index idx_requests_to_status on public.connection_requests (to_id, status);

-- 4. MESSAGES (only allowed between mutually accepted, non-blocked connections)
create table public.messages (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references public.profiles (id) on delete cascade,
  recipient_id uuid not null references public.profiles (id) on delete cascade,
  body text not null check (char_length(trim(body)) >= 1 and char_length(body) <= 2000),
  sent_at timestamptz not null default now(),
  check (sender_id <> recipient_id)
);

create index idx_messages_pair_time
  on public.messages (least(sender_id, recipient_id), greatest(sender_id, recipient_id), sent_at);
create index idx_messages_sender_id on public.messages (sender_id);
create index idx_messages_recipient_id on public.messages (recipient_id);

-- 5. REPORTS (private moderation log)
create table public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references public.profiles (id) on delete cascade,
  reported_id uuid not null references public.profiles (id) on delete cascade,
  reason text not null default 'Safety concern',
  created_at timestamptz not null default now()
);

create index idx_reports_reporter_id on public.reports (reporter_id);
create index idx_reports_reported_id on public.reports (reported_id);

-- Non-recursive SECURITY DEFINER helpers in private schema (caller must be authenticated)
create or replace function app_private.current_user_college()
returns text language sql stable security definer set search_path = '' as $$
  select coalesce(college, '') from public.profiles where id = (select auth.uid());
$$;

create or replace function app_private.current_user_gender()
returns text language sql stable security definer set search_path = '' as $$
  select coalesce(gender, '') from public.profiles where id = (select auth.uid());
$$;

create or replace function app_private.is_blocked_between(a uuid, b uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select (select auth.uid()) is not null and exists (
    select 1 from public.blocks
    where (blocker_id = a and blocked_id = b)
       or (blocker_id = b and blocked_id = a)
  );
$$;

create or replace function app_private.are_connected(a uuid, b uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select (select auth.uid()) is not null and exists (
    select 1 from public.connection_requests
    where status = 'accepted'
      and ((from_id = a and to_id = b) or (from_id = b and to_id = a))
  );
$$;

revoke all on all functions in schema app_private from public, anon;
grant execute on function app_private.current_user_college() to authenticated;
grant execute on function app_private.current_user_gender() to authenticated;
grant execute on function app_private.is_blocked_between(uuid, uuid) to authenticated;
grant execute on function app_private.are_connected(uuid, uuid) to authenticated;

-- Enable RLS on all tables
alter table public.profiles enable row level security;
alter table public.blocks enable row level security;
alter table public.connection_requests enable row level security;
alter table public.messages enable row level security;
alter table public.reports enable row level security;

-- Lock down Data API grants (authenticated only, no anon access to user tables)
revoke all on public.profiles, public.blocks, public.connection_requests, public.messages, public.reports from anon;
grant select, insert, update on public.profiles to authenticated;
grant select, insert, delete on public.blocks to authenticated;
grant select, insert, update on public.connection_requests to authenticated;
grant select, insert on public.messages to authenticated;
grant insert on public.reports to authenticated;

-- Profiles RLS (non-recursive, cached auth.uid())
create policy "profiles_select_visible"
  on public.profiles for select
  to authenticated
  using (
    id = (select auth.uid())
    or (
      visible = true
      and not app_private.is_blocked_between((select auth.uid()), id)
      and (
        who_can_see = 'everyone'
        or (who_can_see = 'same_college' and college <> '' and college = app_private.current_user_college())
        or (who_can_see = 'women_only' and app_private.current_user_gender() = 'Woman')
      )
    )
  );

create policy "profiles_insert_own"
  on public.profiles for insert
  to authenticated
  with check (id = (select auth.uid()));

create policy "profiles_update_own"
  on public.profiles for update
  to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

-- Safe public view: never leaks other users' email, and masks company when hidden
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

-- Blocks RLS
create policy "blocks_select_own"
  on public.blocks for select
  to authenticated
  using (blocker_id = (select auth.uid()));

create policy "blocks_insert_own"
  on public.blocks for insert
  to authenticated
  with check (blocker_id = (select auth.uid()));

create policy "blocks_delete_own"
  on public.blocks for delete
  to authenticated
  using (blocker_id = (select auth.uid()));

-- Minimal RPC so users can see names/avatars of people they blocked in order to unblock them
create or replace function app_private.get_my_blocked_users()
returns table (
  blocked_id uuid,
  name text,
  avatar_url text,
  blocked_at timestamptz
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    b.blocked_id,
    coalesce(nullif(trim(p.name), ''), 'User') as name,
    coalesce(p.avatar_url, '') as avatar_url,
    b.created_at as blocked_at
  from public.blocks b
  left join public.profiles p on p.id = b.blocked_id
  where (select auth.uid()) is not null
    and b.blocker_id = (select auth.uid())
  order by b.created_at desc;
$$;

revoke all on function app_private.get_my_blocked_users() from public, anon;
grant execute on function app_private.get_my_blocked_users() to authenticated;

create or replace function public.get_my_blocked_users()
returns table (
  blocked_id uuid,
  name text,
  avatar_url text,
  blocked_at timestamptz
)
language sql
stable
security invoker
set search_path = ''
as $$
  select * from app_private.get_my_blocked_users();
$$;

revoke all on function public.get_my_blocked_users() from public, anon;
grant execute on function public.get_my_blocked_users() to authenticated;

-- Connection requests RLS
create policy "requests_select_participant"
  on public.connection_requests for select
  to authenticated
  using (from_id = (select auth.uid()) or to_id = (select auth.uid()));

create policy "requests_insert_sender"
  on public.connection_requests for insert
  to authenticated
  with check (
    from_id = (select auth.uid())
    and status = 'pending'
    and not app_private.is_blocked_between(from_id, to_id)
  );

create policy "requests_update_participant"
  on public.connection_requests for update
  to authenticated
  using (from_id = (select auth.uid()) or to_id = (select auth.uid()))
  with check (from_id = (select auth.uid()) or to_id = (select auth.uid()));

-- Messages RLS: strictly mutually connected & not blocked
create policy "messages_select_connected"
  on public.messages for select
  to authenticated
  using (
    (sender_id = (select auth.uid()) or recipient_id = (select auth.uid()))
    and not app_private.is_blocked_between(sender_id, recipient_id)
  );

create policy "messages_insert_connected"
  on public.messages for insert
  to authenticated
  with check (
    sender_id = (select auth.uid())
    and app_private.are_connected(sender_id, recipient_id)
    and not app_private.is_blocked_between(sender_id, recipient_id)
  );

-- Reports RLS
create policy "reports_insert_own"
  on public.reports for insert
  to authenticated
  with check (reporter_id = (select auth.uid()));

-- Storage bucket for avatars (public read, 2 MB image limit, owner-only write including upsert)
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('avatars', 'avatars', true, 2097152, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update
  set file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

create policy "avatars_public_read"
  on storage.objects for select
  using (bucket_id = 'avatars');

create policy "avatars_owner_select"
  on storage.objects for select
  to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "avatars_owner_insert"
  on storage.objects for insert
  to authenticated
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "avatars_owner_update"
  on storage.objects for update
  to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text)
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "avatars_owner_delete"
  on storage.objects for delete
  to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

-- Enable Realtime on messages & connection_requests
alter publication supabase_realtime add table public.messages;
alter publication supabase_realtime add table public.connection_requests;

-- 6. DEVICE TOKENS (push notifications; multi-device, owner-only RLS)
create table public.device_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  token text not null unique,
  platform text not null check (platform in ('android', 'ios', 'web')),
  updated_at timestamptz not null default now()
);

create index idx_device_tokens_user_id on public.device_tokens (user_id);

alter table public.device_tokens enable row level security;
revoke all on public.device_tokens from anon;
grant select, insert, update, delete on public.device_tokens to authenticated;
grant select, delete on public.device_tokens to service_role;

create policy "device_tokens_select_own"
  on public.device_tokens for select
  to authenticated
  using (user_id = (select auth.uid()));

create policy "device_tokens_insert_own"
  on public.device_tokens for insert
  to authenticated
  with check (user_id = (select auth.uid()));

create policy "device_tokens_update_own"
  on public.device_tokens for update
  to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy "device_tokens_delete_own"
  on public.device_tokens for delete
  to authenticated
  using (user_id = (select auth.uid()));

-- Reassigns a device token to the current authenticated user safely across account switches
create or replace function app_private.claim_device_token(p_token text, p_platform text)
returns void language plpgsql security definer set search_path = '' as $$
declare
  v_uid uuid := (select auth.uid());
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;
  if p_token is null or char_length(trim(p_token)) = 0 then
    raise exception 'Invalid device token';
  end if;
  if p_platform not in ('android', 'ios', 'web') then
    raise exception 'Invalid platform';
  end if;

  insert into public.device_tokens (user_id, token, platform, updated_at)
  values (v_uid, trim(p_token), p_platform, now())
  on conflict (token) do update
    set user_id = excluded.user_id,
        platform = excluded.platform,
        updated_at = now();
end;
$$;

revoke all on function app_private.claim_device_token(text, text) from public, anon;
grant execute on function app_private.claim_device_token(text, text) to authenticated;

create or replace function public.claim_device_token(p_token text, p_platform text)
returns void language sql security invoker set search_path = '' as $$
  select app_private.claim_device_token(p_token, p_platform);
$$;

revoke all on function public.claim_device_token(text, text) from public, anon;
grant execute on function public.claim_device_token(text, text) to authenticated;

-- 7. NOTIFICATIONS (populated exclusively by app_private triggers)
create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  type text not null check (type in ('connection_request', 'request_accepted', 'new_message')),
  actor_id uuid references public.profiles (id) on delete set null,
  title text not null,
  body text not null,
  data jsonb not null default '{}'::jsonb,
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create index idx_notifications_user_created on public.notifications (user_id, created_at desc);
create index idx_notifications_actor_id on public.notifications (actor_id);

alter table public.notifications enable row level security;
revoke all on public.notifications from anon;
grant select, update on public.notifications to authenticated;

create policy "notifications_select_own"
  on public.notifications for select
  to authenticated
  using (user_id = (select auth.uid()));

create policy "notifications_update_own"
  on public.notifications for update
  to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create or replace function app_private.enqueue_message_notification()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  sender_name text;
begin
  if app_private.is_blocked_between(new.sender_id, new.recipient_id) then
    return new;
  end if;

  select coalesce(nullif(trim(name), ''), 'Someone')
    into sender_name
    from public.profiles
   where id = new.sender_id;

  insert into public.notifications (user_id, type, actor_id, title, body, data)
  values (
    new.recipient_id,
    'new_message',
    new.sender_id,
    coalesce(sender_name, 'New message'),
    left(new.body, 140),
    jsonb_build_object(
      'route', 'chat',
      'participant_id', new.sender_id::text,
      'message_id', new.id::text
    )
  );
  return new;
end;
$$;

create trigger trg_enqueue_message_notification
  after insert on public.messages
  for each row execute function app_private.enqueue_message_notification();

create or replace function app_private.enqueue_request_notification()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  actor_name text;
begin
  if tg_op = 'INSERT' and new.status = 'pending' then
    if app_private.is_blocked_between(new.from_id, new.to_id) then
      return new;
    end if;

    select coalesce(nullif(trim(name), ''), 'Someone')
      into actor_name
      from public.profiles
     where id = new.from_id;

    insert into public.notifications (user_id, type, actor_id, title, body, data)
    values (
      new.to_id,
      'connection_request',
      new.from_id,
      'New connection request',
      coalesce(actor_name, 'Someone') || ' wants to connect',
      jsonb_build_object(
        'route', 'circles',
        'request_id', new.id::text,
        'from_id', new.from_id::text
      )
    );
  elsif tg_op = 'UPDATE' and old.status = 'pending' and new.status = 'accepted' then
    if app_private.is_blocked_between(new.from_id, new.to_id) then
      return new;
    end if;

    select coalesce(nullif(trim(name), ''), 'Someone')
      into actor_name
      from public.profiles
     where id = new.to_id;

    insert into public.notifications (user_id, type, actor_id, title, body, data)
    values (
      new.from_id,
      'request_accepted',
      new.to_id,
      'Connection accepted',
      coalesce(actor_name, 'Someone') || ' accepted your request. Say hi!',
      jsonb_build_object(
        'route', 'chat',
        'participant_id', new.to_id::text,
        'request_id', new.id::text
      )
    );
  end if;
  return new;
end;
$$;

create trigger trg_enqueue_request_notification
  after insert or update on public.connection_requests
  for each row execute function app_private.enqueue_request_notification();

revoke all on function app_private.enqueue_message_notification() from public, anon, authenticated;
revoke all on function app_private.enqueue_request_notification() from public, anon, authenticated;

-- 8. PRIVATE LOCATION MATCHING
create table app_private.profile_locations (
  user_id uuid primary key references auth.users (id) on delete cascade,
  latitude double precision not null check (latitude between -90 and 90),
  longitude double precision not null check (longitude between -180 and 180),
  updated_at timestamptz not null default now()
);

alter table app_private.profile_locations enable row level security;
revoke all on table app_private.profile_locations from public, anon, authenticated;

create table app_private.profile_postal_areas (
  user_id uuid primary key references auth.users (id) on delete cascade,
  pincode text not null
    check (pincode ~ '^[1-9][0-9]{5}$')
);

alter table app_private.profile_postal_areas enable row level security;
revoke all on table app_private.profile_postal_areas
  from public, anon, authenticated;
create index idx_profile_postal_areas_pincode
  on app_private.profile_postal_areas (pincode);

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
      when nearby.distance_km <= 4 then 'Within 4 km'
      when nearby.distance_km <= 7 then 'Within 7 km'
      else 'Within 10 km'
    end,
    row_number() over (order by nearby.distance_km, nearby.id)::integer
  from nearby
  order by nearby.distance_km, nearby.id;
$$;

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

revoke all on function public.save_my_location(double precision, double precision)
  from public, anon;
revoke all on function public.clear_my_location() from public, anon;
revoke all on function public.my_location_matching_enabled() from public, anon;
revoke all on function public.get_my_location_bands() from public, anon;
revoke all on function public.save_my_pincode(text) from public, anon;
revoke all on function public.get_my_pincode() from public, anon;
revoke all on function public.get_my_postal_area_matches() from public, anon;

grant execute on function public.save_my_location(double precision, double precision)
  to authenticated;
grant execute on function public.clear_my_location() to authenticated;
grant execute on function public.my_location_matching_enabled() to authenticated;
grant execute on function public.get_my_location_bands() to authenticated;
grant execute on function public.save_my_pincode(text) to authenticated;
grant execute on function public.get_my_pincode() to authenticated;
grant execute on function public.get_my_postal_area_matches() to authenticated;

notify pgrst, 'reload schema';
