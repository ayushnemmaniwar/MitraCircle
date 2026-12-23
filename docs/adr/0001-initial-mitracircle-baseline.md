---
adr: "0001"
title: Initial MitraCircle Prototype Baseline
status: Accepted
date: 2026-12-23
baseline_commit: 5cda0f0
tags:
  - baseline
  - product-scope
  - frontend
  - prototype
  - storage
  - onboarding
  - profile
  - discovery
  - filters
  - connections
  - chat
  - privacy
  - safety
  - data-minimization
  - location
  - hyderabad
supersedes: null
superseded_by: null
---

# 0001 — Initial MitraCircle Prototype Baseline

- **Status:** Accepted
- **Date:** 2026-12-23
- **Baseline Commit:** `5cda0f0` (`Build MitraCircle product prototype`, prior to follow-up safety/UX PRs)
- **Tags:** `baseline`, `product-scope`, `frontend`, `prototype`, `storage`, `onboarding`, `profile`, `discovery`, `filters`, `connections`, `chat`, `privacy`, `safety`, `data-minimization`, `location`, `hyderabad`
- **Deciders:** Ayush Nemmaniwar, Contributors

## Context

People relocating to a new city (initially focused on **Hyderabad**, e.g. Kondapur, Madhapur, Gachibowli) often struggle to find friends outside their office. Shared background—college, school, hometown, company, language, and interests—builds trust faster than random proximity alone.

Before building a full backend or organizing offline events, we needed a fast, clickable prototype to validate the core user journey: **sign up → discover people → filter → send & accept a connection request → chat 1-on-1**.

## Decision

We built the initial MitraCircle prototype (`5cda0f0`) with the following baseline decisions:

### 1. Product Scope: Connection-Only (No Team-Run Events)
- No platform-organized or curated events ("Weekend Circle" ops are deferred).
- The app focuses on 5 core screens plus onboarding:
  - **Discover** — curated sections (`Made for you`, `Around your corner`, `Your campus, your people`, `Work has its perks`, `A familiar hello`).
  - **Search** — multi-filter discovery (`city`, `locality`, `radius`, `college`, `school`, `company`, `hometown`, `language`, `interest`) with sort options (`relevance`, `distance`, `recent`).
  - **Connections** — `My connections`, `Received`, and `Sent requests` tabs.
  - **Messages** — 1-on-1 chat, unlocked **only after** a connection request is mutually accepted.
  - **My Profile** — profile completion bar, preview modal, edit form, privacy toggle, and demo reset.
  - **2-Step Registration** — Step 1 (`name`, `email`, `password`, `city`, optional `age`) and Step 2 (`locality`, `college`, `company`, `bio`, `photo URL`, `languages`, `interests`).

### 2. Frontend-Only Stack (No Backend Yet)
- Built as a client-side SPA using **React 18**, **TypeScript**, **Vite 6**, **Tailwind CSS 3**, and **`lucide-react`**.
- All state persists in browser **`localStorage`** (`mitracircle-prototype-v1`) seeded from `src/data/mockUsers.ts` (26 profiles across Hyderabad, Bengaluru, Pune, and Chennai, plus sample pending/accepted requests and conversations).
- This keeps iteration speed high while testing flows with real users before investing in servers, auth, or databases.

### 3. Early Data-Minimization Choices
- **Excluded** exact street/home address, exact current flat/PG address, and religion fields from the `Profile` model (`src/types.ts`).
- Required mutual acceptance before opening a chat window.
- Included basic safety controls inside the profile modal (`Report profile`, `Block this person`) and a global `Profile visibility` switch on `My Profile`.
- Computed shared-background highlights (`sharedDetails` & `matchingScore` in `src/utils.ts`) to explain *why* two users might click.

## Consequences

### Positive
- Fast, clean, mobile-responsive interactive prototype ready to test with newcomers right away.
- Zero infrastructure cost or risk of exposing real user PII during early validation.
- Clear baseline separation between *who you match with* (shared background) and *when you can message* (mutual accept only).
- Avoided collecting the riskiest fields (`home address`, `current PG address`, `religion`) from day one.

### Negative / Known Baseline Gaps (As of `5cda0f0`)
- **Distance precision mismatch:** Search UI states *"We only show approximate distance — never exact locations,"* yet `ProfileCard`, `ProfileModal`, and the `Search` radius filter still expose decimal distances (e.g. `2.1 km`, `1.4 km away`, `1/3/5 km` filters).
- **No verification layer:** College and company names are self-declared with no email verification badge, leaving room for impersonation in a real rollout.
- **Unrestricted requests:** Clicking `Connect` sends an immediate 1-click request with no required intro message and no daily request cap, creating spam risk.
- **Coarse privacy controls:** `Profile visibility` is all-or-nothing (everyone vs. hidden)—no options for `Same college only`, `Women only`, or hiding company name before connecting.
- **Chat & empty-search friction:** New chats open blank without starter prompts; the chat header lacks quick `Block`/`Report` actions; strict filter searches with `0` results show an empty dead end.
- **No real backend or security enforcement:** Authentication, blocking, visibility filtering, and chats live solely in `localStorage` and cannot yet be relied upon for real-world user data.
- **Retention & monetization unresolved:** A connection-only directory risks users leaving for WhatsApp once they meet 2–3 people; long-term retention and revenue model remain open questions.

## Alternatives Considered

- **Include platform-hosted offline events in v1 (Weekend Circle ops):** Deferred to keep scope small and avoid turning the founding team into an event-planning operation before validating demand.
- **Collect a full 12+ field biodata (including home/current address and religion):** Rejected due to onboarding friction, privacy risk, and discomfort surfaced during user-reaction testing.
- **Build a full backend/database before prototyping:** Deferred—validating the UX and gathering feedback via a frontend-only prototype first avoids wasted engineering effort.
