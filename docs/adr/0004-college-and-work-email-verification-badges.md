---
adr: "0004"
title: College and Work Email Verification Badges
status: Accepted
date: 2026-12-23
tags:
  - verification
  - auth
  - onboarding
  - profile
  - discovery
  - filters
  - safety
  - privacy
  - women-safety
supersedes: null
superseded_by: null
---

# 0004 — College and Work Email Verification Badges

- **Status:** Accepted
- **Date:** 2026-12-23
- **Tags:** `verification`, `auth`, `onboarding`, `profile`, `discovery`, `filters`, `safety`, `privacy`, `women-safety`
- **PR:** [#3](https://github.com/ayushnemmaniwar/MitraCircle/pull/3) (`feat/verified-badge`)
- **Deciders:** Ayush Nemmaniwar, Contributors

## Context

In the baseline prototype ([ADR 0001](0001-initial-mitracircle-baseline.md)), anyone could type any college or company name freely during sign-up or profile editing. In our city-onboarding simulation, unverified alumni/company labels were immediately exploited by fake profiles to bypass trust filters and win higher acceptance rates than real users.

## Decision

Introduce a lightweight, visible verification model in the prototype to demonstrate trust signals before adding real email OTP infrastructure:

- Added optional `verified` and `verifiedBy` (`'College email' | 'Work email' | ''`) fields to `Profile` (`src/types.ts`).
- Added `detectVerification(email)` in `src/utils.ts` that distinguishes college/work domains from common personal domains (`gmail.com`, `yahoo.com`, etc.).
- Seeded both verified and unverified profiles in `src/data/mockUsers.ts` so testers can compare how both states look.
- Added a reusable `VerifiedBadge` component shown on `ProfileCard`, `ProfileModal`, `Connections`, and `My Profile`.
- Added a **`Verified profiles only`** filter checkbox on `Search` and a plain email hint during Step 1 sign-up.

## Consequences

### Positive
- Users can immediately spot real college/company-verified peers and filter out unverified accounts.
- Encourages newcomers to sign up with a college or work email without blocking personal-email testers during the prototype phase.
- Builds trust for alumni WhatsApp admins and HR onboarding partners evaluating the app.

### Negative / Trade-offs
- Prototype domain check is client-side only—a real launch must send and verify an actual one-time code or magic link to the email address.
- Some legitimate newcomers (e.g., between jobs or without alumni email access) may appear unverified until alternative checks (such as alumni invite codes or LinkedIn verification) are added.

## Alternatives Considered

- **Government ID / Aadhaar KYC at signup:** Rejected for v1—too invasive and high-friction for a casual friend-finding app, and creates heavy data-protection liability.
- **No verification at all:** Rejected—proven in simulation to attract impersonators and drive women and alumni admins away.
