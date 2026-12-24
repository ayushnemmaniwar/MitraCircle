# MitraCircle — Product Checklist & Roadmap

Simple, product-level checklist so we always know **what's already built** and **what to build next**. Keep items in plain English — update this file in the same PR whenever a feature ships.

For *why* we made key product/tech decisions, see [`docs/adr/`](adr/README.md).

---

## Done (Live on `main`)

### Accounts & Onboarding
- [x] Real Sign Up & Log In screens (Email + Password, no demo bypass)
- [x] Continue with Google sign-in (returns straight to app on Android)
- [x] Email confirmation flow + Forgot password reset link
- [x] Server-verified college & work email badges (`✓`) — cannot be spoofed
- [x] Mandatory 2-step onboarding for brand-new users (saved to Supabase)
- [x] Full Edit Profile screen (name, optional age, gender, bio, city, area, hometown, school, college, batch, role, company, previous company, languages, up to 3 interests)
- [x] Log out cleanly from Profile

### Discovery & Matching
- [x] Discover feed grouped by shared background (*People you might click with*, *Same area*, *Same college*, *Same language*)
- [x] Search + filters (`Verified only`, area band, city, college, hometown, language, interest)
- [x] Empty-search fallback suggestions so results never look dead
- [x] Coarse area bands only (`Same area` / `Nearby` / `Same city`) — no exact km distance

### Connections & Chat
- [x] Send connection requests with a required short intro note (`8–200` chars)
- [x] Anti-spam cap of **3 connection requests per day** (enforced on server)
- [x] Accept / decline incoming requests + tab badge count
- [x] 1:1 Realtime chat restricted strictly to mutually accepted, non-blocked connections
- [x] Icebreaker / chat starter prompts

### Trust, Privacy & Safety
- [x] No exact home/PG address, GPS coordinates, or religion field stored
- [x] Audience visibility controls (`Everyone`, `Same college only`, `Women only`)
- [x] Option to hide company until connected
- [x] Block & report menu inside chat (blocked users disappear from discovery, requests, and chat)
- [x] Quiet Disconnect option (in Chat & Connected tab) + Blocked people list with Unblock (under Profile → Privacy)
- [x] All privacy, verification, and anti-spam rules enforced in Postgres (RLS + triggers)

### Notifications, Branding & App Setup
- [x] Free push notifications on Android (FCM) for new requests, accepted requests, and new messages — skips blocked users, taps open Chat / Circles
- [x] Foreground notification banners + Android 13+ permission prompt + token cleanup on logout
- [x] Custom **MitraCircle** M-orbit adaptive icon (full-bleed on Pixel/Android 8+) + proper `MitraCircle` app name on Android & Web (1024px master ready for iOS)
- [x] Flutter Android/Web runners, locked dependencies, hardened `.gitignore`, CI checks, README, and ADRs (`0001`–`0012`)

---

## Up Next (MVP Polish Before First 50 Real Users)

### High Priority
- [ ] **Make app fully compatible with iOS** *(alongside Android)*:
  - [x] Generate `mobile/ios/` on a Mac with Xcode (`flutter create --platforms=ios .`)
  - [x] Apply 1024px **MitraCircle** icon (`mobile/assets/icon/mitracircle_icon.png`) and set display name to `MitraCircle`
  - [x] Configure iOS deep link (`CFBundleURLTypes` for `io.mitracircle.app://login-callback/`) for email confirmation & Google Sign-In
  - [ ] Configure iOS push notifications (`GoogleService-Info.plist` + APNs key in Firebase) *(deferred — requires paid Apple Developer Program; see below)*
  - [ ] Add **Sign in with Apple** (required on iOS alongside Google Sign-In)
- [ ] **Real 2-person end-to-end testing on Android AND iOS** — full loop across two real accounts & both platforms (Sign up / Google login → Onboarding → Edit Profile → Discover & Filters → Request → Accept → Chat → Push while app is closed → Block / Unblock / Disconnect)
- [ ] **Profile photo (avatar) upload** — let users pick/replace a photo in Edit Profile & Onboarding (Storage bucket is already live)
- [ ] **Real-world chat reliability** — failed-send error/retry button instead of silently ignoring offline errors, plus lighter incremental Realtime message updates

### Medium Priority (Trust & UX)
- [ ] **In-app notifications inbox** — view past alerts and mark them read (`public.notifications` table is already live)
- [ ] **Notification controls / quiet hours** — let users mute message pushes without turning off requests
- [ ] **Edit / delete own connection request or message** (e.g. withdraw pending request, unsent message)
- [ ] **Reset daily 3-request cap at IST midnight** (currently resets at UTC midnight / `05:30 IST`)
- [ ] **Google OAuth verification** — move Google Cloud consent screen out of "Testing" mode so any Gmail user can log in without allowlisting
- [ ] **Enable Leaked Password Protection** in Supabase Auth settings (flagged by security advisor)

---

## Later (Before Public Play Store / App Store Launch)

### Store Requirements
- [ ] **In-app Delete Account** button (required by Google Play & Apple App Store)
- [ ] **Privacy Policy & Terms** page + Safety guidelines link
- [ ] **Native launch screen** (`flutter_native_splash`) so cold starts don't flash white
- [ ] **Android Play Store & iOS TestFlight/App Store release** — unique bundle/application ID (replace `com.example.mitracircle`), release signing keystore, TestFlight & Play Internal Testing builds

### Growth & Optional Social Auth
- [ ] **LinkedIn (OIDC) sign-in** — create real LinkedIn Developer app credentials and add button to Login screen
- [ ] **Referral / invite link** — help early users invite college batchmates in Hyderabad
- [ ] **Basic moderation dashboard** — simple admin view for `public.reports`
- [ ] **Crash & analytics monitoring** (e.g. free Firebase Crashlytics)
- [ ] **Update `README.md`** to reflect Email + Password / Google OAuth + push notification setup

---

## Not Doing Right Now (Explicitly Deferred)

- [ ] **iOS push notifications (APNs)** — deferred until enrolling in the paid Apple Developer Program ($99/year); the current free Apple Personal Team provisioning profile does not allow the `aps-environment` / Push Notifications capability or generating an APNs `.p8` key. When ready: add `GoogleService-Info.plist` to `mobile/ios/Runner/`, upload the `.p8` key in Firebase Cloud Messaging, enable Push Notifications + Background Modes (`remote-notification`) in Xcode, add an `apns` block to `supabase/functions/send-push/index.ts` (and redeploy), and verify `getAPNSToken()` readiness before `getToken()` in `mobile/lib/services/push_service.dart`.
- [ ] **Weekend Circle / team-run events** — deferred until core 1:1 discovery & connection loop is validated with real users
- [ ] **Phone / SMS OTP login** — skipped (requires paid Twilio/SMS provider)
- [ ] **Exact distance / map view** — intentionally excluded for safety & privacy
- [ ] **Close legacy React PRs** (#2, #4, #5) — features are already built into Flutter; keep repo focused on mobile

---

## How We Use This File

1. When you start a feature, open a small PR and move it up or tweak wording if scope changes.
2. When it merges to `main`, change `- [ ]` to `- [x]` and move it under **Done**.
3. If a change introduces an important product, privacy, or architecture choice, add a short ADR in [`docs/adr/`](adr/README.md).
