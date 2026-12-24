# Architecture & Product Decision Records (ADRs)

This folder tracks important product, privacy, and technical decisions made for **MitraCircle** so the team always knows *what* we decided and *why*.

## Index

| ADR | Title | Status | Date | Tags |
| :--- | :--- | :--- | :--- | :--- |
| [0001](0001-initial-mitracircle-baseline.md) | Initial MitraCircle Prototype Baseline | Accepted | 2026-12-23 | `baseline`, `product-scope`, `frontend`, `prototype`, `onboarding`, `discovery`, `chat`, `privacy`, `safety`, `hyderabad` |
| [0002](0002-chat-starters-safety-and-search-fallback.md) | Chat Starter Prompts, In-Chat Safety Menu, and Empty-Search Fallback | Accepted | 2026-12-23 | `chat`, `discovery`, `filters`, `safety`, `blocking`, `moderation`, `ui`, `prototype` |
| [0004](0004-college-and-work-email-verification-badges.md) | College and Work Email Verification Badges | Accepted | 2026-12-23 | `verification`, `auth`, `onboarding`, `profile`, `discovery`, `filters`, `safety`, `privacy`, `women-safety` |
| [0007](0007-choose-flutter-and-supabase-for-mobile.md) | Choose Flutter and Supabase for the Production Mobile App | Accepted | 2026-12-23 | `mobile`, `frontend`, `backend`, `storage`, `auth`, `api`, `filters`, `chat`, `verification`, `privacy` |
| [0008](0008-supabase-schema-and-rls-security-design.md) | Supabase Postgres Schema, RLS Security, Triggers, and Storage Design | Accepted | 2026-12-23 | `backend`, `storage`, `auth`, `privacy`, `safety`, `verification`, `anti-spam`, `blocking`, `data-minimization`, `performance` |
| [0009](0009-email-password-and-google-auth-flow.md) | Email + Password and Google OAuth Auth Flow with Mandatory Onboarding Gate | Accepted | 2026-12-24 | `auth`, `onboarding`, `profile`, `verification`, `mobile`, `privacy`, `safety`, `ui` |
| [0010](0010-push-notifications-fcm-and-edge-function.md) | Push Notifications via FCM HTTP v1, Supabase Triggers, and `send-push` Edge Function | Accepted | 2026-12-24 | `notifications`, `backend`, `mobile`, `api`, `privacy`, `safety`, `blocking`, `connections`, `chat`, `performance` |
| [0011](0011-flutter-runners-lockfile-and-gitignore.md) | Track Flutter Runners and `pubspec.lock` While Ignoring Secrets and Local State | Accepted | 2026-12-24 | `mobile`, `frontend`, `backend`, `privacy`, `auth`, `performance` |
| [0012](0012-disconnect-and-unblock-flows.md) | Quiet Disconnect Flow, Blocked Users List, and Minimal Unblock RPC | Accepted | 2026-12-24 | `connections`, `chat`, `blocking`, `privacy`, `safety`, `backend`, `api`, `ui` |
| [0013](0013-remove-daily-connection-request-limit.md) | Remove Daily 3-Request Connection Cap | Accepted | 2026-12-24 | `connections`, `anti-spam`, `product-scope`, `backend`, `ui`, `safety` |
| [0014](0014-optional-private-location-matching.md) | Optional Private Location Matching | Accepted | 2026-12-24 | `location`, `privacy`, `safety`, `discovery`, `filters`, `backend`, `data-minimization` |

## Standard Tags

Reuse these lowercase kebab-case tags in each ADR's YAML frontmatter so humans and LLMs can find related decisions easily:

- **Scope & Strategy:** `baseline`, `product-scope`, `prototype`, `events`, `monetization`, `b2b`, `hyderabad`
- **User Flows:** `onboarding`, `profile`, `discovery`, `filters`, `connections`, `chat`, `notifications`
- **Trust, Privacy & Safety:** `privacy`, `safety`, `verification`, `location`, `anti-spam`, `moderation`, `blocking`, `women-safety`, `data-minimization`
- **Tech & Architecture:** `frontend`, `mobile`, `backend`, `storage`, `auth`, `api`, `performance`, `ui`

Quick search tip:

```bash
grep -rn "privacy" docs/adr/
```

## How to Add a New ADR

1. Copy [`0000-template.md`](0000-template.md) to a new file named `NNNN-short-title.md` (next sequential number).
2. Fill in the YAML frontmatter and pick 3–10 tags from the **Standard Tags** list (add a new tag to the list above if truly needed).
3. Keep the language plain and concise — explain the context, the decision, the trade-offs, and any alternatives you ruled out.
4. Add a row (including tags) to the **Index** table above in the same PR as your change.
5. Never rewrite an accepted ADR's history; if a decision changes later, mark the old ADR `Superseded` with `superseded_by: NNNN` and add a new ADR.
