---
adr: "0013"
title: Remove Daily 3-Request Connection Cap
status: Accepted
date: 2026-12-24
tags:
  - connections
  - anti-spam
  - product-scope
  - backend
  - ui
  - safety
supersedes: null
superseded_by: null
---

# 0013 — Remove Daily 3-Request Connection Cap

- **Status:** Accepted
- **Date:** 2026-12-24
- **Tags:** `connections`, `anti-spam`, `product-scope`, `backend`, `ui`, `safety`
- **Deciders:** Ayush Nemmaniwar, Contributors

## Context

Earlier prototypes and [ADR 0008](0008-supabase-schema-and-rls-security-design.md) enforced a hard cap of **3 connection requests per day** via both the Flutter UI and the `trg_enforce_daily_request_limit` Postgres trigger. In early community growth and real-device testing, limiting newcomers who just moved to a new city to only 3 intros a day creates unnecessary friction and slows down organic circle building.

## Decision

Remove the **3 requests/day cap** from both the backend and the Flutter app:
- Dropped trigger `trg_enforce_daily_request_limit` and function `app_private.enforce_daily_request_limit()` on live Supabase (`remove_daily_request_limit` migration) and mirrored in `supabase/schema.sql`.
- Removed `dailyRequestLimit`, `requestsSentToday()`, `requestsLeftToday`, and the *"X of 3 requests left today"* UI counters/guards from `mobile/lib/`.
- **Kept other anti-spam and safety guardrails intact:**
  - Short intro note still required (`8–200` trimmed chars)
  - Unique pending request per pair (no duplicate spam to the same person)
  - Server-verified college/work badges (`✓`), audience visibility controls, blocking, reporting, and quiet disconnect

## Consequences

### Positive
- Newcomers can reach out freely to everyone relevant in their city, college, hometown, or company on day one.
- Removes the UTC-vs-IST midnight reset quirk (`05:30 IST`) completely.
- Simplifies both client UI and database trigger logic.

### Negative / Trade-offs
- Slightly higher exposure to mass-request spam once the user base grows; we can reintroduce a generous dynamic cap or abuse throttling later if real reports or metrics justify it.

## Alternatives Considered
- **Raise the cap to 10 or 20/day instead:** Deferred — still adds friction and reset-timezone complexity before we have real spam signals.
- **Keep the cap only for unverified users:** Good future fallback if spam appears, not needed yet.
