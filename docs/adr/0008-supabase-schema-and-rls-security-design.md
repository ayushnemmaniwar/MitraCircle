---
adr: "0008"
title: Supabase Postgres Schema, RLS Security, Triggers, and Storage Design
status: Accepted
date: 2026-12-23
tags:
  - backend
  - storage
  - auth
  - privacy
  - safety
  - verification
  - anti-spam
  - blocking
  - data-minimization
  - performance
supersedes: null
superseded_by: null
---

# 0008 — Supabase Postgres Schema, RLS Security, Triggers, and Storage Design

- **Status:** Accepted
- **Date:** 2026-12-23
- **Tags:** `backend`, `storage`, `auth`, `privacy`, `safety`, `verification`, `anti-spam`, `blocking`, `data-minimization`, `performance`
- **Deciders:** Anurag Pola

## Context

[ADR 0007](0007-choose-flutter-and-supabase-for-mobile.md) locked in Flutter + Supabase for the production mobile app, and our earlier product/safety ADRs (0001–0006) established strict privacy and anti-spam rules: no exact home/PG address, no religion field, no exact km distance, server-verified email badges, audience privacy controls (`who_can_see`, `hide_company_until_connected`), blocking, reporting, a 3 connection requests/day cap with required intro notes, and connected-only chat.

Because Supabase exposes `public` tables directly over PostgREST, every rule must be enforced **in Postgres itself** via schema constraints, triggers, views, grants, and Row-Level Security (RLS) — not just in the Flutter UI.

## Decision

Implement the live backend in Postgres 17 (Mumbai `ap-south-1`, defined in [`supabase/schema.sql`](../../supabase/schema.sql)) with the following structure and security model:

### 1. Core Tables (5 tables in `public`)
- **`public.profiles`** — keyed 1:1 to `auth.users(id)` (`on delete cascade`). Stores only onboarding and filter fields (`city`, coarse `locality`, `hometown`, `school`, `college`, `graduation_year`, `company`, `previous_companies[]`, `profession`, `languages[]`, `interests[]`, `discovery_range` ∈ `Same area | Nearby | Whole city`, privacy toggles, and verification status). `previous_company` remains as a backward-compatible field. Intentionally omits exact home/PG addresses, coordinates/km distances, and religion.
- **`public.blocks`** — composite PK `(blocker_id, blocked_id)` with `blocker_id <> blocked_id`. Drives bilateral hiding across discovery, connection requests, and messaging.
- **`public.connection_requests`** — tracks `pending | accepted | rejected | cancelled` between `from_id` and `to_id`, requires an intro `note` (`8–200` trimmed chars), enforces a unique pending request per unordered pair (`least(from_id, to_id), greatest(from_id, to_id)`), and enforces the **3/day cap** (excluding `cancelled`) via a `BEFORE INSERT` trigger.
- **`public.messages`** — stores 1:1 text messages (`1–2000` trimmed chars) restricted strictly to mutually accepted, non-blocked pairs.
- **`public.reports`** — insert-only safety reporting log for `authenticated` users (no client `SELECT`/`UPDATE`/`DELETE` policies so reports stay private to moderators/admins).

### 2. Private `app_private` Schema for `SECURITY DEFINER` Logic
All `SECURITY DEFINER` functions and triggers live in a non-exposed `app_private` schema (`revoke all from public, anon; grant usage to authenticated`), with `set search_path = ''` and explicit `revoke all ... from public, anon`:
- `compute_profile_verification()` (trigger) — reads `auth.users.email` and `email_confirmed_at` directly on insert/update so clients **cannot spoof `verified = true`**; sets `College email` for `.edu`/`.ac.in`/`alumni` domains, `Work email` for other non-personal domains, and `''` for consumer domains (`gmail.com`, `yahoo.com`, `outlook.com`, etc.).
- `enforce_daily_request_limit()` (trigger) — rejects a 4th non-cancelled request on the same UTC day.
- `current_user_college()`, `current_user_gender()` — avoid Postgres RLS infinite recursion when `profiles` policies check the viewer's own row.
- `is_blocked_between(a, b)`, `are_connected(a, b)` — check `auth.uid() is not null` and keep cross-table RLS policies clean and consistent.

### 3. Safe Read View (`public.public_profiles`)
- Created `WITH (security_invoker = true)` so it always respects underlying RLS on `public.profiles`.
- Masks `email` as `''` for every row except the viewer's own.
- Masks `company`, `previous_company`, and `previous_companies[]` when `hide_company_until_connected = true` and the viewer is neither the owner nor mutually connected.

### 4. Strict Data API Grants & RLS Policies
- All `anon` privileges are revoked from the 5 tables and `public.public_profiles` (unauthenticated REST calls return `HTTP 401`).
- Least-privilege grants for `authenticated`: e.g. `messages` has `SELECT, INSERT` only; `reports` has `INSERT` only; `blocks` has `SELECT, INSERT, DELETE` only.
- Every RLS policy explicitly uses `TO authenticated` (never deprecated `auth.role()`), caches `(select auth.uid())` for performance, and includes both `USING` and `WITH CHECK` on `UPDATE` policies.

### 5. Indexes, Storage & Realtime
- **Indexes:** B-tree indexes on `profiles (city, locality)`, `college`, `company`, `hometown`; GIN indexes on `languages` and `interests` for fast array filtering; unordered pair + timestamp index on `messages`; foreign-key indexes including `idx_messages_sender_id`, `idx_messages_recipient_id`, `idx_blocks_blocked_id`, `idx_reports_reporter_id`, and `idx_reports_reported_id`.
- **Storage:** public-read `avatars` bucket with owner-folder-scoped (`(storage.foldername(name))[1] = (select auth.uid())::text`) `SELECT`, `INSERT`, `UPDATE`, and `DELETE` policies so profile photo upserts work safely.
- **Realtime:** enabled on `public.messages` and `public.connection_requests` (not on `profiles`, `blocks`, or `reports` to minimize broadcast surface).

### 6. Migrations & Verification
Schema changes are applied via named Supabase migrations (`initial_mitracircle_schema`, `add_messages_sender_index`) and mirrored in `supabase/schema.sql`. Verified with Supabase Security Advisor (`0` lints), Performance Advisor (`0` unindexed FKs), and unauthenticated REST checks (`HTTP 401`).

## Consequences
### Positive
- Client bugs or tampered requests cannot bypass verification badges, 3/day limits, blocking, email masking, or connected-only chat.
- Zero `SECURITY DEFINER` endpoints are exposed on the public Data API.
- Schema matches the free Supabase tier cleanly with no extra edge functions or cron jobs needed for MVP.

### Negative / Trade-offs
- **Daily cap uses UTC midnight** (`date_trunc('day', now())`), which resets at `05:30 IST` instead of `00:00 IST`; acceptable for MVP and can switch to `Asia/Kolkata` later if users notice.
- **No edit/delete for messages or profiles** from the client yet (keeps auditability and safety logs simple for MVP).
- **Personal email allow/blocklist is hardcoded** in `compute_profile_verification()`; a small curated university/company domain table may be needed later as false positives/negatives appear.
- **Public `avatars` bucket** allows anyone with a direct image URL to view an avatar; signed URLs can be added later if stricter photo privacy is requested.

## Alternatives Considered
- **Enforcing rules in Flutter client code only:** Rejected — anyone with the publishable key could call PostgREST directly and bypass limits, verification, or blocks.
- **Putting `SECURITY DEFINER` helpers in `public`:** Rejected — Postgres grants `EXECUTE` to `PUBLIC` by default, exposing internal helpers as callable API endpoints.
- **Using PostGIS / lat-lng columns for radius search:** Rejected — contradicts data minimization and ADR 0003 (no exact distance/coordinates stored); coarse `city` + `locality` + `discovery_range` is safer and simpler.
- **Separate `connections` table in addition to `connection_requests`:** Rejected for MVP — deriving mutual connections from `connection_requests` where `status = 'accepted'` avoids dual-write drift; we can materialize a table later if query volume demands it.
