---
adr: "0010"
title: Push Notifications via FCM HTTP v1, Supabase Triggers, and send-push Edge Function
status: Accepted
date: 2026-12-24
tags:
  - notifications
  - backend
  - mobile
  - api
  - privacy
  - safety
  - blocking
  - connections
  - chat
  - performance
supersedes: null
superseded_by: null
---

# 0010 — Push Notifications via FCM HTTP v1, Supabase Triggers, and `send-push` Edge Function

- **Status:** Accepted
- **Date:** 2026-12-24
- **Tags:** `notifications`, `backend`, `mobile`, `api`, `privacy`, `safety`, `blocking`, `connections`, `chat`, `performance`
- **Deciders:** Ayush Nemmaniwar, Contributors

## Context

Supabase Realtime (`messages` and `connection_requests`) keeps chats synced only while MitraCircle is open on screen. For real users to notice incoming requests, accepted connections, or new messages when the app is backgrounded or closed, we need true OS-level push notifications — staying on a **\$0 / free-tier stack**.

## Decision

Implement end-to-end push notifications using **Firebase Cloud Messaging (FCM HTTP v1)** + **Supabase Postgres triggers** + a **Supabase Edge Function** (`send-push`):

### 1. Database Schema (`public.device_tokens` & `public.notifications`)
- **`public.device_tokens`** — supports multiple devices per user (`user_id`, unique `token`, `platform` ∈ `android | ios | web`, `updated_at`), with FK `user_id -> public.profiles(id) on delete cascade`. `anon` revoked; `authenticated` users can `SELECT`, `INSERT`, `UPDATE`, and `DELETE` strictly their own rows.
- **`public.notifications`** — single queue/log table (`user_id`, `type` ∈ `connection_request | request_accepted | new_message`, `actor_id`, `title`, `body`, `data` JSONB, `read_at`, `created_at`). `anon` revoked; `authenticated` gets `SELECT` and `UPDATE` only on own rows (no client `INSERT`, so users cannot forge notifications).
- **Indexes:** `idx_device_tokens_user_id`, `idx_notifications_user_created`, and `idx_notifications_actor_id` (zero unindexed FKs).

### 2. Trigger Functions in `app_private`
`SECURITY DEFINER` triggers (`set search_path = ''`, revoked from `public, anon, authenticated`) populate `public.notifications` automatically and **skip blocked pairs** via `app_private.is_blocked_between()`:
- `enqueue_message_notification()` (`AFTER INSERT ON public.messages`) — truncates body preview to `140` chars, payload `route: 'chat'`.
- `enqueue_request_notification()` (`AFTER INSERT OR UPDATE ON public.connection_requests`) — fires on `INSERT` (`status = 'pending'`, `route: 'circles'`) and on `UPDATE` (`pending` → `accepted`, `route: 'chat'`).

### 3. Edge Function (`supabase/functions/send-push/index.ts`)
- Triggered by a Supabase **Database Webhook** on `INSERT` into `public.notifications` (`MytraCircle_Webhook`).
- Deployed with `verify_jwt: false` because it authenticates callers using a **constant-time comparison** of `x-webhook-secret` against `PUSH_WEBHOOK_SECRET` (fails closed with `500`/`401` if unset or mismatched).
- Uses `FIREBASE_SERVICE_ACCOUNT` (stored in Supabase Edge Function Secrets — never in git or client code) to mint an OAuth2 token and call FCM HTTP v1 (`android.priority = 'high'`, `channel_id = 'mitracircle_default'`).
- Automatically deletes stale/unregistered tokens (`404` or `UNREGISTERED`) from `public.device_tokens`.

### 4. Flutter Client (`mobile/lib/services/push_service.dart`)
- Uses `firebase_core`, `firebase_messaging`, and `flutter_local_notifications` (channel `mitracircle_default` with `Importance.high`).
- Requests `POST_NOTIFICATIONS` permission on Android 13+, shows foreground banners via `flutter_local_notifications`, and handles tap-to-open navigation (`chat` with `participant_id` or `circles` tab) from foreground, background, and terminated states.
- Syncs token **both** on `onAuthStateChange` (returning users) **and** right after `saveProfile()` succeeds (so first-time users don't hit the `profiles` FK before onboarding completes), and unregisters the token on `signOut()`.
- `mobile/android/app/build.gradle.kts` sets **`compileSdk = 37`** (required by `flutter_local_notifications` and `androidx.core:core-ktx:1.19.0`) and applies `com.google.gms.google-services` **conditionally** when `google-services.json` exists so fresh clones and CI still build.

## Consequences

### Positive
- Completely free tier across both Firebase (FCM) and Supabase (DB triggers + Edge Functions).
- Single notification queue/webhook simplifies future throttling, quiet hours, or in-app notification inbox UI.
- Blocked users never trigger push alerts, and logged-out devices stop receiving alerts for the prior account.

### Negative / Trade-offs
- **Secrets must be managed outside git:** `google-services.json` is gitignored (public repo), `FIREBASE_SERVICE_ACCOUNT` and `PUSH_WEBHOOK_SECRET` live only in Supabase Secrets, and the Database Webhook is configured in the Dashboard.
- **iOS APNs not wired yet** — requires a Mac with Xcode + paid Apple Developer account (\$99/year) to upload an APNs key to Firebase and configure `GoogleService-Info.plist`.
- **No batching/quiet hours yet** — rapid chat messages currently send one push per message.

## Alternatives Considered
- **OneSignal / Expo Push:** Rejected — adds another vendor/account; Expo Push doesn't fit our native Flutter stack, and FCM is Google's native free transport anyway.
- **Single `profiles.fcm_token` column:** Rejected — breaks multi-device users and mixes private device tokens with discoverable profile rows.
- **Triggering FCM directly from the Flutter client:** Rejected — impossible to secure without exposing Firebase server credentials.
