---
adr: "0009"
title: Email + Password and Google OAuth Auth Flow with Mandatory Onboarding Gate
status: Accepted
date: 2026-12-24
tags:
  - auth
  - onboarding
  - profile
  - verification
  - mobile
  - privacy
  - safety
  - ui
supersedes: null
superseded_by: null
---

# 0009 — Email + Password and Google OAuth Auth Flow with Mandatory Onboarding Gate

- **Status:** Accepted
- **Date:** 2026-12-24
- **Tags:** `auth`, `onboarding`, `profile`, `verification`, `mobile`, `privacy`, `safety`, `ui`
- **Deciders:** Ayush Nemmaniwar, Contributors

## Context

Earlier iterations opened straight into the 5-tab app using hardcoded seed profiles, with authentication hidden inside a Profile-tab bottom sheet expecting a 6-digit Email OTP code. Testing on a real Android device surfaced two blockers:

1. **Supabase Free-plan email templates:** Projects created on or after June 3, 2026 cannot edit email templates (`{{ .Token }}`) on the built-in mailer without custom SMTP or a paid plan — so new users received a confirmation **link** pointing to `http://localhost:3000` instead of a 6-digit OTP code.
2. **Real-app entry UX:** We needed proper **Sign Up / Log In** screens with no demo bypass, a mandatory first-time onboarding gate that persists to Supabase, and a full **Edit Profile** screen (`name`, optional `age` 18–100, `bio`, coarse locality, education, work, languages, interests).

## Decision

1. **Dedicated `AuthScreen` as the root gate** (`mobile/lib/screens/auth_screen.dart`):
   - Replaces the hidden OTP bottom sheet and removes the *"Try demo"* bypass button.
   - Provides a **Log In / Sign Up** toggle, password visibility controls, confirm password, live college/work badge eligibility hint, **Forgot password?** bottom sheet, and an email-confirmation / resend card.
   - Adds **Continue with Google** via `supabase.auth.signInWithOAuth(OAuthProvider.google, authScreenLaunchMode: LaunchMode.externalApplication)` so Google allows OAuth on Android (avoiding WebView `disallowed_useragent` blocks).
2. **Use Supabase's default Email + Password provider with `Confirm email` ON** (`mailer_autoconfirm: false`):
   - Prevents unowned/fake emails from getting a session or spoofing a college/work `✓` badge (`app_private.compute_profile_verification()` requires `auth.users.email_confirmed_at IS NOT NULL`).
3. **Mobile deep link callback:** `io.mitracircle.app://login-callback/`
   - Passed as `emailRedirectTo` / `redirectTo` on native platforms, registered in Supabase **Redirect URLs** (and recommended as **Site URL** fallback), and handled by an `<intent-filter>` in `AndroidManifest.xml`.
4. **4-state `HomeShell` routing:**
   - Signed out → `AuthScreen`
   - Signed in, profile loading → minimal loading spinner (no onboarding flash)
   - Signed in, no `public_profiles` row → mandatory 2-step `OnboardingScreen` (with locked auth email and **Sign out** escape hatch)
   - Signed in, profile present → 5-tab app (`Discover`, `Search`, `Circles`, `Chat`, `Profile`)
5. **Full `EditProfileScreen` + server-enforced `saveProfile()`:**
   - Returns `Future<String?>` so Postgres errors surface cleanly in the UI.
   - Constructs a fresh `Profile` on save so clearing optional fields like `age` persists as `null`, and always forces `id = auth.uid()` and `email = auth.email()`.
   - Keeps `verified`, `verified_by`, and `joined_at` read-only / server-managed.

## Consequences

### Positive
- Zero SMTP server, SMS provider, or paid plan required for real sign-up, login, password reset, and Google OAuth.
- No fake demo user ever leaks into the real signed-out experience.
- Returning users never hit onboarding accidentally, and brand-new users cannot enter the main app without saving a valid profile row.

### Negative / Trade-offs
- **LinkedIn (OIDC) deferred** until a real LinkedIn Developer Portal Client ID + Secret are created (avoided shipping a broken button).
- **No Sign in with Apple yet** — will be required before publishing to the iOS App Store alongside Google Sign-In (\$99/year Apple Developer Program).
- **Google OAuth test mode** requires adding test Gmail addresses in Google Cloud Console until Google consent-screen verification is completed.
- **No timed/animated splash screen** — intentionally skipped; `HomeShell`'s loading state covers session checks, and a native OS launch screen (`flutter_native_splash`) is deferred until store launch.

## Alternatives Considered
- **6-digit Email OTP via custom SMTP:** Rejected for MVP — requires provisioning/paying for an SMTP sender or domain just to edit Supabase templates.
- **Phone / SMS OTP:** Rejected — requires paid third-party providers (Twilio, MessageBird, Vonage, etc.).
- **Anonymous sign-in / Web3 wallets:** Rejected — breaks persistent identity, weakens trust, and complicates RLS (`is_anonymous` users still carry the `authenticated` Postgres role).
- **Keeping a "Try demo" button on `AuthScreen`:** Rejected per product decision so the app opens directly into a real account flow.
