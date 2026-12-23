-- MitraCircle — Supabase Postgres Schema & Row-Level Security (RLS)
-- Implements ADRs 0001–0007: data minimization, coarse area matching,
-- email verification badges, 3 req/day cap, audience privacy, blocking, and chat.

create extension if not exists pgcrypto;

-- 1. PROFILES (no exact home address, current PG address, or religion stored)
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  name text not null check (char_length(trim(name)) >= 2),
  email text not null unique,
  age int check (age is null or (age >= 18 and age <= 100)),
  gender text default '',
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
returns trigger language plpgsql as $$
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

-- 5. REPORTS (basic moderation log)
create table if not exists public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references public.profiles (id) on delete cascade,
  reported_id uuid not null references public.profiles (id) on delete cascade,
  reason text not null default 'Safety concern',
  created_at timestamptz not null default now()
);

-- Helpers for RLS
create or replace function public.is_blocked_between(a uuid, b uuid)
returns boolean language sql stable security definer as $$
  select exists (
    select 1 from public.blocks
    where (blocker_id = a and blocked_id = b)
       or (blocker_id = b and blocked_id = a)
  );
$$;

create or replace function public.are_connected(a uuid, b uuid)
returns boolean language sql stable security definer as $$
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

-- Profiles RLS: respects visible, blocks, same_college, and women_only
create policy "profiles_select_visible"
  on public.profiles for select
  using (
    id = auth.uid()
    or (
      visible = true
      and not public.is_blocked_between(auth.uid(), id)
      and (
        who_can_see = 'everyone'
        or (who_can_see = 'same_college' and college <> '' and college = (select p.college from public.profiles p where p.id = auth.uid()))
        or (who_can_see = 'women_only' and (select p.gender from public.profiles p where p.id = auth.uid()) = 'Woman')
      )
    )
  );

create policy "profiles_insert_own" on public.profiles for insert with check (id = auth.uid());
create policy "profiles_update_own" on public.profiles for update using (id = auth.uid());

-- Blocks RLS
create policy "blocks_own" on public.blocks for all using (blocker_id = auth.uid()) with check (blocker_id = auth.uid());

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
create policy "reports_insert_own" on public.reports for insert with check (reporter_id = auth.uid());

-- Enable Realtime on messages & connection_requests
alter publication supabase_realtime add table public.messages;
alter publication supabase_realtime add table public.connection_requests;
