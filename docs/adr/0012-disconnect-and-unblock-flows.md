---
adr: "0012"
title: Quiet Disconnect Flow, Blocked Users List, and Minimal Unblock RPC
status: Accepted
date: 2026-12-24
tags:
  - connections
  - chat
  - blocking
  - privacy
  - safety
  - backend
  - api
  - ui
supersedes: null
superseded_by: null
---

# 0012 — Quiet Disconnect Flow, Blocked Users List, and Minimal Unblock RPC

- **Status:** Accepted
- **Date:** 2026-12-24
- **Tags:** `connections`, `chat`, `blocking`, `privacy`, `safety`, `backend`, `api`, `ui`
- **Deciders:** Ayush Nemmaniwar, Contributors

## Context

Users could block someone from an incoming request or inside chat, and report them, **but had no way to**:
- Quietly **disconnect** from an existing connection without escalating to a block.
- View or **unblock** people they had blocked earlier (since `profiles` RLS intentionally hides blocked users from `public.public_profiles`).

## Decision

1. **Disconnect (quiet removal, without blocking):**
   - Exposed in **Chat 3-dot menu** (`View profile` → `Disconnect` → `Report person` → `Block this person`) and in a 3-dot menu next to **Message** on **Connections → Connected**.
   - Always requires a confirmation dialog explaining that messaging stops until reconnected and that it does not block the other person.
   - Updates the accepted `connection_requests` row to `status = 'cancelled'` (reusing the existing `check` constraint).
   - **Sends zero push notifications** (`enqueue_request_notification` only fires on `INSERT pending` and `UPDATE pending → accepted`), hides the conversation from `activeConversations`, and immediately stops new messages via RLS `are_connected()`.
2. **Unblock (dedicated `BlockedUsersScreen`):**
   - Accessed from **Profile → Privacy card → Blocked people (N)**.
   - Shows a confirmation dialog and **only deletes the row in `public.blocks`** — never auto-restores the previous connection or chat.
3. **Minimal `get_my_blocked_users()` RPC:**
   - Implemented as a `SECURITY DEFINER` function in non-exposed `app_private` with a `SECURITY INVOKER` wrapper in `public`, `set search_path = ''`, revoked from `public, anon`, granted to `authenticated`.
   - Returns **only** `(blocked_id, name, avatar_url, blocked_at)` strictly for `blocker_id = auth.uid()` — never exposes email, company, college, or location of a blocked user.

## Consequences

### Positive
- Users have a low-friction, non-confrontational way to end a connection without resorting to Block.
- Mistakes in blocking are cleanly reversible without weakening `public.public_profiles` RLS.
- Zero extra tables, zero new statuses, and zero notification leaks on disconnect or unblock.

### Negative / Trade-offs
- **Reusing `status = 'cancelled'`** means analytics cannot distinguish a sender-cancelled pending request from a post-acceptance disconnect without inspecting history/timestamps (we can add a separate `'disconnected'` status later if metrics need it).
- **Historical messages remain readable in the DB** for safety/audit; the UI hides the thread once disconnected.

## Alternatives Considered
- **Adding a new `disconnected` status enum immediately:** Deferred — reusing `'cancelled'` avoids schema migration churn and works cleanly with existing triggers and daily-cap counting.
- **Relaxing `public.profiles` RLS so blockers can read blocked users:** Rejected — risks accidentally leaking full profile data (college/company/locality) in discovery or queries.
- **Sending a push notification on Disconnect:** Rejected — creates awkward friction and discourages users from leaving connections comfortably.
