---
adr: "0007"
title: Choose Flutter and Supabase for the Production Mobile App
status: Accepted
date: 2026-12-23
tags:
  - mobile
  - frontend
  - backend
  - storage
  - auth
  - api
  - filters
  - chat
  - verification
  - privacy
supersedes: null
superseded_by: null
---

# 0007 — Choose Flutter and Supabase for the Production Mobile App

- **Status:** Accepted
- **Date:** 2026-12-23
- **Tags:** `mobile`, `frontend`, `backend`, `storage`, `auth`, `api`, `filters`, `chat`, `verification`, `privacy`
- **Deciders:** Ayush Nemmaniwar, Contributors

## Context

MitraCircle started as a React + TypeScript + Vite web prototype using `localStorage` ([ADR 0001](0001-initial-mitracircle-baseline.md)) to validate flows quickly. For the real launch, we want:

- A **real mobile app** (Android first for India, iOS later) — **not** a PWA.
- The **cheapest / free stack** possible until real growth justifies paying.
- High reliability for a codebase **mostly written and maintained by AI agents**, meaning human familiarity with the existing React prototype is *not* the deciding factor.

## Decision

Lock in **Flutter + Supabase** for the production mobile app:

### 1. Mobile App: **Flutter (Dart)**
- One language (Dart), one cohesive SDK, one strict compiler (`dart analyze`), and one widget/rendering engine.
- Pixel-identical UI across Android and iOS—no platform-specific scroll, shadow, or layout drift to debug separately.
- Unlimited **free local builds** (`flutter build apk` / `flutter build ipa`) with no dependency on paid cloud-build queues.

### 2. Backend: **Supabase (Free Tier)**
- **Postgres database** — cleanly handles MitraCircle's multi-attribute filtering (`college`, `school`, `company`, `hometown`, `language`, `area`) and connection states.
- **Row-Level Security (RLS)** — enforces privacy rules on the server (`whoCanSee`, `blockedIds`, `hideCompanyUntilConnected`, daily request caps) instead of trusting the client.
- **Built-in Auth** — supports real email OTP / magic-link verification for college and work domains ([ADR 0004](0004-college-and-work-email-verification-badges.md)).
- **Realtime & Storage** — powers 1-on-1 chat and profile photo uploads out of the box via the official `supabase_flutter` SDK.

### 3. Expected Costs
- **Dev & early hosting:** `$0` (Flutter local builds + Supabase free tier).
- **App Store fees (only unavoidable cost):** `$25` one-time for Google Play (launch Android first); `$99/year` for Apple App Store once Android traction is proven.

## Consequences

### Positive
- Fewer broken dependency/upgrade cycles for AI agents compared to layered JS/native-bridge stacks.
- Clear compiler errors make agent-driven refactoring and automated tests fast and predictable.
- Real Postgres + RLS gives MitraCircle proper server-side safety and accurate filtering from day one.
- Keeps monthly running cost at `$0` through early Hyderabad launch and validation.

### Negative / Trade-offs
- Cannot directly copy-paste UI components from the React web prototype (though product flows, rules, and data model carry straight over via our ADRs).
- No built-in free over-the-air (OTA) UI updates out of the box—visual updates go through standard Play Store / App Store review cycles.
- Supabase free tier projects can pause after inactivity and have usage limits that will require upgrading once active user count grows.

## Alternatives Considered

- **React Native (Expo):** Strong runner-up with Expo Go and OTA updates, but its layered JS/TS/Metro/npm/native-bridge stack creates more dependency and version-mismatch failure modes for agents over time, and real push/native modules still require custom development builds.
- **PWA (installable website):** Explicitly ruled out—we want a real mobile app store experience.
- **Capacitor (web wrapper):** Rejected for production—acceptable for quick tests, weaker native polish for chat keyboards and scrolling.
- **Pure Native (Kotlin + Swift):** Rejected—maintaining two separate codebases doubles development effort, bugs, and QA with no real upside for a profiles + filters + chat app.
- **Firebase (Firestore):** Viable free tier, but Postgres (Supabase) is a much cleaner fit for multi-filter discovery queries and relational privacy rules.
