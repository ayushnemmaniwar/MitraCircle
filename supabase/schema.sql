-- MitraCircle — Supabase Postgres Schema, Triggers, Views, Storage & RLS
-- Safe to run once (and idempotent on re-run) in Supabase Dashboard → SQL Editor.
-- Implements ADRs 0001–0007: data minimization, coarse area matching, server-verified
-- email badges, 3 req/day cap, audience privacy, blocking, and connected-only chat.

create extension if not exists pgcrypto;

-- 1. PROFILES (no exact home address, current PG address, religion, or km distance)
create table if not exists public.profiles (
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

create index if not exists idx_profiles_city_locality on public.profiles (city, locality);
create index if not exists idx_profiles_college on public.profiles (college);
create index if not exists idx_profiles_company on public.profiles (company);
create index if not exists idx_profiles_hometown on public.profiles (hometown);
create index if not exists idx_profiles_languages on public.profiles using gin (languages);
create index if not exists idx_profiles_interests on public.profiles using gin (interests);

-- Server-side verification badge trigger (prevents clients from spoofing verified = true)
create or replace function public.compute_profile_verification()
returns trigger language plpgsql security definer set search_path = public, auth as $$
declare
  confirmed_email text;
  confirmed_at timestamptz;
  domain text;
  personal_domains text[] := array[
    'gmail.com', 'yahoo.com', 'outlook.com', 'hotmail.com',
    'icloud.com', 'example.com', 'proton.me'
  ];
begin
  select email, email_confirmed_at
    into confirmed_email, confirmed_at
    from auth.users
   where id = new.id;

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

drop trigger if exists trg_compute_profile_verification on public.profiles;
create trigger trg_compute_profile_verification
  before insert or update on public.profiles
  for each row execute function public.compute_profile_verification();

-- 2. BLOCKS
create table if not exists public.blocks (
  blocker_id uuid not null references public.profiles (id) on delete cascade,
  blocked_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  check (blocker_id <> blocked_id)
);

-- 3. CONNECTION REQUESTS (requires intro note + 3/day cap enforced by trigger)
create table if not exists public.connection_requests (
  id uuid primary key default gen_random_uuid(),
  from_id uuid not null references public.profiles (id) on delete cascade,
  to_id uuid not null references public.profiles (id) on delete cascade,
  status text not null default 'pending'
    check (status in ('pending', 'accepted', 'rejected', 'cancelled')),
  note text not null check (char_length(trim(note)) >= 8 and char_length(note) <= 200),
  created_at timestamptz not null default now(),
  check (from_id <> to_id)
);

create unique index if not exists idx_unique_pending_pair
  on public.connection_requests (least(from_id, to_id), greatest(from_id, to_id))
  where status = 'pending';

create or replace function public.enforce_daily_request_limit()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  sent_today int;
begin
  select count(*) into sent_today
  from public.connection_requests
  where from_id = new.from_id
    and status <> 'cancelled'
    and created_at >= date_trunc('day', now());

  if sent_today >= 3 then
    raise exception 'Daily limit of 3 connection requests reached';
  end if;
  return new;
end;
$$;

drop trigger if exists trg_enforce_daily_request_limit on public.connection_requests;
create trigger trg_enforce_daily_request_limit
  before insert on public.connection_requests
  for each row execute function public.enforce_daily_request_limit();

-- 4. MESSAGES (only allowed between mutually accepted, non-blocked connections)
create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references public.profiles (id) on delete cascade,
  recipient_id uuid not null references public.profiles (id) on delete cascade,
  body text not null check (char_length(trim(body)) >= 1 and char_length(body) <= 2000),
  sent_at timestamptz not null default now(),
  check (sender_id <> recipient_id)
);

create index if not exists idx_messages_pair_time
  on public.messages (least(sender_id, recipient_id), greatest(sender_id, recipient_id), sent_at);

-- 5. REPORTS (private moderation log)
create table if not exists public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references public.profiles (id) on delete cascade,
  reported_id uuid not null references public.profiles (id) on delete cascade,
  reason text not null default 'Safety concern',
  created_at timestamptz not null default now()
);

-- Non-recursive SECURITY DEFINER helpers for RLS
create or replace function public.current_user_college()
returns text language sql stable security definer set search_path = public as $$
  select coalesce(college, '') from public.profiles where id = auth.uid();
$$;

create or replace function public.current_user_gender()
returns text language sql stable security definer set search_path = public as $$
  select coalesce(gender, '') from public.profiles where id = auth.uid();
$$;

create or replace function public.is_blocked_between(a uuid, b uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.blocks
    where (blocker_id = a and blocked_id = b)
       or (blocker_id = b and blocked_id = a)
  );
$$;

create or replace function public.are_connected(a uuid, b uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.connection_requests
    where status = 'accepted'
      and ((from_id = a and to_id = b) or (from_id = b and to_id = a))
  );
$$;

-- Enable RLS on all tables
alter table public.profiles enable row level security;
alter table public.blocks enable row level security;
alter table public.connection_requests enable row level security;
alter table public.messages enable row level security;
alter table public.reports enable row level security;

-- Drop existing policies safely so script is re-runnable
drop policy if exists "profiles_select_visible" on public.profiles;
drop policy if exists "profiles_insert_own" on public.profiles;
drop policy if exists "profiles_update_own" on public.profiles;
drop policy if exists "blocks_own" on public.blocks;
drop policy if exists "requests_select_participant" on public.connection_requests;
drop policy if exists "requests_insert_sender" on public.connection_requests;
drop policy if exists "requests_update_participant" on public.connection_requests;
drop policy if exists "messages_select_connected" on public.messages;
drop policy if exists "messages_insert_connected" on public.messages;
drop policy if exists "reports_insert_own" on public.reports;

-- Profiles RLS (non-recursive)
create policy "profiles_select_visible"
  on public.profiles for select
  using (
    id = auth.uid()
    or (
      visible = true
      and not public.is_blocked_between(auth.uid(), id)
      and (
        who_can_see = 'everyone'
        or (who_can_see = 'same_college' and college <> '' and college = public.current_user_college())
        or (who_can_see = 'women_only' and public.current_user_gender() = 'Woman')
      )
    )
  );

create policy "profiles_insert_own" on public.profiles for insert with check (id = auth.uid());
create policy "profiles_update_own" on public.profiles for update using (id = auth.uid()) with check (id = auth.uid());

-- Safe public view: never leaks other users' email, and masks company when hidden
create or replace view public.public_profiles
with (security_invoker = true) as
select
  p.id,
  p.name,
  case when p.id = auth.uid() then p.email else '' end as email,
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
    when p.id = auth.uid()
      or not p.hide_company_until_connected
      or public.are_connected(auth.uid(), p.id)
    then p.company
    else ''
  end as company,
  case
    when p.id = auth.uid()
      or not p.hide_company_until_connected
      or public.are_connected(auth.uid(), p.id)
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
  p.joined_at
from public.profiles p;

-- Blocks RLS
create policy "blocks_own"
  on public.blocks for all
  using (blocker_id = auth.uid())
  with check (blocker_id = auth.uid());

-- Connection requests RLS
create policy "requests_select_participant"
  on public.connection_requests for select
  using (from_id = auth.uid() or to_id = auth.uid());

create policy "requests_insert_sender"
  on public.connection_requests for insert
  with check (from_id = auth.uid() and not public.is_blocked_between(from_id, to_id));

create policy "requests_update_participant"
  on public.connection_requests for update
  using (from_id = auth.uid() or to_id = auth.uid());

-- Messages RLS: strictly mutually connected & not blocked
create policy "messages_select_connected"
  on public.messages for select
  using (
    (sender_id = auth.uid() or recipient_id = auth.uid())
    and not public.is_blocked_between(sender_id, recipient_id)
  );

create policy "messages_insert_connected"
  on public.messages for insert
  with check (
    sender_id = auth.uid()
    and public.are_connected(sender_id, recipient_id)
    and not public.is_blocked_between(sender_id, recipient_id)
  );

-- Reports RLS
create policy "reports_insert_own"
  on public.reports for insert
  with check (reporter_id = auth.uid());

-- Storage bucket for avatars (public read, owner-only write)
insert into storage.buckets (id, name, public)
values ('avatars', 'avatars', true)
on conflict (id) do nothing;

drop policy if exists "avatars_public_read" on storage.objects;
drop policy if exists "avatars_owner_insert" on storage.objects;
drop policy if exists "avatars_owner_update" on storage.objects;
drop policy if exists "avatars_owner_delete" on storage.objects;

create policy "avatars_public_read"
  on storage.objects for select
  using (bucket_id = 'avatars');

create policy "avatars_owner_insert"
  on storage.objects for insert
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

create policy "avatars_owner_update"
  on storage.objects for update
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

create policy "avatars_owner_delete"
  on storage.objects for delete
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

-- Enable Realtime safely on messages & connection_requests
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'messages'
  ) then
    alter publication supabase_realtime add table public.messages;
  end if;

  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'connection_requests'
  ) then
    alter publication supabase_realtime add table public.connection_requests;
  end if;
end $$;
