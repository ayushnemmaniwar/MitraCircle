---
adr: "0006"
title: Audience Privacy Controls and Hide Company Until Connected
status: Accepted
date: 2026-12-23
tags:
  - privacy
  - women-safety
  - safety
  - profile
  - discovery
  - onboarding
  - data-minimization
  - ui
supersedes: null
superseded_by: null
---

# 0006 — Audience Privacy Controls and Hide Company Until Connected

- **Status:** Accepted
- **Date:** 2026-12-23
- **Tags:** `privacy`, `women-safety`, `safety`, `profile`, `discovery`, `onboarding`, `data-minimization`, `ui`
- **PR:** [#5](https://github.com/ayushnemmaniwar/MitraCircle/pull/5) (`feat/women-privacy-controls`)
- **Deciders:** Ayush Nemmaniwar, Contributors

## Context

In the baseline prototype ([ADR 0001](0001-initial-mitracircle-baseline.md)), privacy visibility was all-or-nothing: either **every** user in the city could see your profile and company, or you were completely hidden.

In our city-onboarding simulation, cautious newcomers—especially women relocating alone and working professionals—hesitated to join unless they could restrict *who* can discover them and hide their workplace until they choose to connect.

## Decision

Add simple, granular audience and workplace visibility controls right inside `My Profile` and Step 2 onboarding:

- Added optional `whoCanSee?: 'everyone' | 'same_college' | 'women_only'` and `hideCompanyUntilConnected?: boolean` to `Profile` (`src/types.ts`).
- Added `canViewerSeeProfile(viewer, target)` in `src/utils.ts` and applied it in both `visibleUsers` and `filterProfiles`.
- Hid company name on `ProfileCard` and `ProfileModal` (showing role / *"Hidden until connected"* instead) whenever `hideCompanyUntilConnected` is enabled and users aren't connected yet.
- Added toggles in **My Profile → Your privacy, your way** and a **Who can see my profile?** selector in Step 2 sign-up.

## Consequences

### Positive
- Makes the app meaningfully safer and more welcoming for women and privacy-conscious professionals.
- Protects workplace privacy from strangers until mutual acceptance.
- Stays simple to understand—two plain toggles instead of a complicated settings maze.

### Negative / Trade-offs
- Narrower visibility (`Same college only` / `Women only`) reduces total match pool size, which can amplify empty search results during early cold start (mitigated by clear copy and broader fallback patterns).
- Visibility rules are enforced client-side in `localStorage` in this prototype and must move to server-side authorization plus real gender/college verification before production launch.

## Alternatives Considered

- **All-or-nothing visibility switch only:** Rejected—forces cautious users to either stay invisible or expose themselves to every stranger.
- **Hide profiles by default with manual invites only:** Rejected—adds too much friction for newcomers who actively want to discover peers.
