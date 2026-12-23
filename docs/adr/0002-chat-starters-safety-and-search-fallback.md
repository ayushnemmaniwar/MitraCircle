---
adr: "0002"
title: Chat Starter Prompts, In-Chat Safety Menu, and Empty-Search Fallback
status: Accepted
date: 2026-12-23
tags:
  - chat
  - discovery
  - filters
  - safety
  - blocking
  - moderation
  - ui
  - prototype
supersedes: null
superseded_by: null
---

# 0002 — Chat Starter Prompts, In-Chat Safety Menu, and Empty-Search Fallback

- **Status:** Accepted
- **Date:** 2026-12-23
- **Tags:** `chat`, `discovery`, `filters`, `safety`, `blocking`, `moderation`, `ui`, `prototype`
- **PR:** [#1](https://github.com/ayushnemmaniwar/MitraCircle/pull/1) (`feat/chat-starters-and-safety`)
- **Deciders:** Ayush Nemmaniwar, Contributors

## Context

In the baseline prototype ([ADR 0001](0001-initial-mitracircle-baseline.md)), three everyday UX and safety friction points showed up during testing and our city-onboarding simulation:

1. **Blank chat windows stall:** New connections often trade `"hi"` → `"what do you do"` → silence because there's nothing concrete to talk about without platform-run events.
2. **Safety actions buried inside the profile modal:** Users inside an active chat had to navigate out to the profile modal to `Report` or `Block` someone, and blocked users weren't filtered out of the active conversation list.
3. **Empty search dead ends:** Combining narrow filters (e.g., college + hometown + area) on a small early user base returned `0` results with no helpful next step, making the app feel broken or empty.

## Decision

Keep the scope connection-only (no events), and add three lightweight UX & safety improvements:

- **One-tap conversation starters in `MessagesPage`:** Show 3 simple chips above the composer (referencing shared college or neighborhood when available) so users can break the ice effortlessly.
- **In-chat safety menu:** Turn the chat header `MoreHorizontal` button into a dropdown with `View profile`, `Report person`, and `Block this person`, and filter `blockedIds` out of `conversations`.
- **Empty-search fallback in `SearchPage`:** When strict filters return `0` matches, show a **Suggested nearby instead** grid of top-matching profiles in the same city alongside `Clear filters`.

## Consequences

### Positive
- Higher chance new connections move past awkward first-message silence.
- Faster, more obvious access to `Block` and `Report` exactly where harassment happens (inside chat).
- Early users on small cities/cohorts see helpful nearby profiles instead of an empty screen.

### Negative / Trade-offs
- Starter prompts are static templates, not AI-generated suggestions—intentionally kept simple for the prototype.
- Blocking and reporting still persist only in client-side `localStorage` until a real backend is added.
- Broader fallback suggestions could briefly confuse users if they miss the *"No exact matches yet"* heading.

## Alternatives Considered

- **Auto-send an icebreaker message on accept:** Rejected—feels robotic and can feel pushy for cautious users; one-tap chips keep the user in control.
- **Relax filters automatically without telling the user:** Rejected—silently changing search results feels misleading; explicitly labelling fallback cards is clearer.
- **Launch curated offline events to spark chat:** Deferred per baseline scope ([ADR 0001](0001-initial-mitracircle-baseline.md)).
