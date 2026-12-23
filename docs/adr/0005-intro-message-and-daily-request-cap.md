---
adr: "0005"
title: Require Short Intro Message and Cap Connection Requests at 3 Per Day
status: Accepted
date: 2026-12-23
tags:
  - connections
  - anti-spam
  - safety
  - women-safety
  - blocking
  - moderation
  - ui
supersedes: null
superseded_by: null
---

# 0005 — Require Short Intro Message and Cap Connection Requests at 3 Per Day

- **Status:** Accepted
- **Date:** 2026-12-23
- **Tags:** `connections`, `anti-spam`, `safety`, `women-safety`, `blocking`, `moderation`, `ui`
- **PR:** [#4](https://github.com/ayushnemmaniwar/MitraCircle/pull/4) (`feat/request-intro-and-limit`)
- **Deciders:** Ayush Nemmaniwar, Contributors

## Context

In the baseline prototype ([ADR 0001](0001-initial-mitracircle-baseline.md)), clicking `Connect` fired an unlimited 1-click connection request with no message. In our city-onboarding simulation, that turned women's inboxes into spam (`10–15` generic `"hey / coffee?"` requests in 48 hours) and drove female sign-ups away, causing severe gender imbalance.

## Decision

Add gentle friction to sending requests while keeping genuine intros effortless:

- Added optional `note?: string` to `ConnectionRequest` (`src/types.ts`) and seeded realistic notes on demo pending requests.
- Added `DAILY_REQUEST_LIMIT = 3` and `requestsSentToday(data)` in `src/utils.ts`.
- Replaced instant 1-click sending with a compact **`IntroRequestModal`** featuring 3 one-tap intro chips (personalized to shared college/hometown when available), a required short note (`>= 8` characters, max `200`), and a live `X of 3 requests left today` counter.
- Displayed sender intro notes in **Connections → Received / Sent**, and added a quick **`Block`** button alongside `Accept` / `Decline` on incoming requests.
- Blocking a user now also rejects any pending requests from them so the notification badge stays clean.

## Consequences

### Positive
- Cuts mass-request spam drastically and makes the app feel intentional rather than swipe-style dating.
- Recipients immediately see *why* someone is reaching out before accepting.
- One-tap intro chips keep effort low for genuine newcomers.

### Negative / Trade-offs
- Slightly adds one extra step (modal click) compared to instant `Connect`.
- Daily limit is currently enforced client-side in `localStorage` and must be enforced server-side when a backend is built.
- Legitimate power-users relocating in Week 1 may wish for more than `3/day` (can tune after observing real acceptance rates).

## Alternatives Considered

- **Unlimited requests with no message:** Rejected—rapidly invites spam and drives cautious users off the platform.
- **Hard cap of 1/day:** Rejected—too slow for a newcomer settling into a city during their first weekend.
- **Paid extra requests:** Rejected for prototype/v1—risks rewarding spammers willing to pay rather than genuine community fit.
