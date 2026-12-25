# MitraCircle

Find verified peers who share your college, hometown, company, or language when you move to a new city — without exposing exact addresses, distances, or personal contact info.

Built with **Flutter** and **Supabase** ([ADR 0007](docs/adr/0007-choose-flutter-and-supabase-for-mobile.md)).

- **What users can do today:** [`docs/USER_FLOWS.md`](docs/USER_FLOWS.md)
- **What's done & what's next:** [`docs/ROADMAP.md`](docs/ROADMAP.md)
- **Decision records:** [`docs/adr/`](docs/adr/README.md)

## Features

- **Discover** — Personalized city welcome and grouped matches (*People you might click with*, *Same area*, *Same college*, *Same language*).
- **Search & Filters** — Keyword search plus filters for `Verified only`, area band (`Same area` / `Nearby` / `Same city`), city, college, hometown, language, and interest, with helpful fallback suggestions when results are empty.
- **Circles (Connections)** — Send connection requests with a required short intro note (`8–200` chars).
- **Chat** — 1:1 Realtime messaging restricted to mutually accepted, non-blocked connections, with starter prompts and an in-chat block/report menu.
- **Email OTP Sign-In & First-Time Onboarding** — Passwordless 6-digit Email OTP login; first-time users are automatically guided through a 2-step onboarding flow persisted to Supabase.
- **Profile & Edit Profile** — Full editable profile (basics, coarse locality, hometown, education, work, languages, interests), completeness tracker, and server-verified college/work email badges (`✓`).
- **Optional Location Matching** — Opt in to foreground location matching; coordinates stay private and matches show only 4/7/10 km bands. An optional pincode can also find same-postal-area profiles without revealing the code.
- **Privacy by Default** — No exact home/PG addresses or religion field. Supports profile visibility controls (`Everyone`, `Same college only`, `Women only`) and hiding company until connected.

## Tech Stack

- **Mobile App:** Flutter (Dart `>=3.4.0 <4.0.0`) with `supabase_flutter` and `geolocator`
- **Backend:** Supabase (Postgres 17, Auth Email OTP, Row-Level Security, Realtime, Storage)
- **CI:** GitHub Actions (`flutter pub get`, `flutter analyze`, `flutter test`)

## Repository Structure

```text
.
├── .github/workflows/flutter.yml   # Flutter CI (analyze + test on mobile/** changes)
├── docs/adr/                       # Architecture & Product Decision Records (ADRs)
├── mobile/                         # Flutter mobile app
│   ├── lib/
│   │   ├── data/                   # AppStore (demo + live Supabase sync) and seed data
│   │   ├── screens/                # Discover, Search, Circles, Chat, Profile, Onboarding, Edit Profile
│   │   ├── widgets/                # Shared UI components
│   │   ├── main.dart               # App entrypoint & Supabase initialization
│   │   ├── models.dart             # Core models & DB serialization
│   │   ├── theme.dart              # App theme & colors
│   │   └── utils.dart              # Matching, area bands, verification hints, privacy rules
│   └── test/                       # Unit tests
└── supabase/schema.sql             # Deployed Postgres schema, triggers, view, storage & RLS
```

## Quick Start

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (stable channel, Dart `>=3.4.0 <4.0.0`)
- Chrome (for quick web preview) or an Android/iOS emulator or device

Platform runner folders (`mobile/android/`, `mobile/ios/`, `mobile/web/`) are intentionally kept out of git while iterating. Generate the ones you need locally once:

```bash
cd mobile
flutter create --platforms=android,web .
```

*(Replace or add `ios` on macOS with Xcode installed. Avoid committing generated runner folders or the dummy `test/widget_test.dart` if `flutter create` recreates it.)*

### 1. Run in Local Demo Mode (Zero Setup)

Without Supabase flags, the app runs immediately with realistic seed data:

```bash
cd mobile
flutter pub get
flutter run -d chrome --web-browser-flag="--window-size=430,900"
```

### 2. Run Against Live Supabase

1. Create a Supabase project and apply [`supabase/schema.sql`](supabase/schema.sql), then the [location matching](supabase/migrations/20261224110000_optional_location_matching.sql), [4/7/10 km bands](supabase/migrations/20261224164500_location_distance_bands_4_7_10.sql), [private pincode matching](supabase/migrations/20261224203500_optional_private_pincode_matching.sql), and [previous employers](supabase/migrations/20261225131000_previous_employers.sql) migrations in order, in the SQL Editor (or via Supabase migrations/MCP).
2. In **Authentication → Email Templates → Magic Link**, make sure `{{ .Token }}` is included so sign-in emails contain the **6-digit OTP code** expected by the app.
3. Run the app with your project URL and **publishable** key (never pass a `service_role` or secret key to the client):

```bash
cd mobile
flutter run -d chrome --web-browser-flag="--window-size=430,900" \
  --dart-define=SUPABASE_URL=https://<your-project-ref>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=sb_publishable_<your-publishable-key>
```

> On an Android emulator or device, omit `-d chrome --web-browser-flag=...` and target your device ID with `-d <device-id>`.

## Database & Security Overview

All rules are enforced in Postgres (not just in the Flutter UI) — see [`supabase/schema.sql`](supabase/schema.sql), the [location migration](supabase/migrations/20261224110000_optional_location_matching.sql), the [previous employers migration](supabase/migrations/20261225131000_previous_employers.sql), and [ADR 0008](docs/adr/0008-supabase-schema-and-rls-security-design.md):

- **RLS-locked tables:** `profiles`, `blocks`, `connection_requests`, `messages`, `reports`, `device_tokens`, `notifications`, and private `app_private.profile_locations`.
- **Safe read view:** `public.public_profiles` (`security_invoker = true`) masks `email` for other users and masks company and previous-employer details until connected when opted in.
- **Private `app_private` schema:** keeps `SECURITY DEFINER` helpers and triggers off the Data API (`compute_profile_verification()`, `enforce_daily_request_limit()`, non-recursive RLS helpers).
- **Private location storage:** opted-in coordinates and optional pincodes live only in private `app_private` tables, with no direct client table access. Authenticated RPCs return coarse distance bands or same-postal-area matches, never coordinates or pincode values.
- **Zero anonymous access:** `anon` privileges are revoked from all user tables and `public_profiles`.
- **Storage & Realtime:** public-read `avatars` bucket with owner-folder-scoped upsert policies; Realtime enabled on `messages` and `connection_requests`.

## Tests & CI

Run locally from `mobile/`:

```bash
flutter analyze
flutter test
```

GitHub Actions ([`.github/workflows/flutter.yml`](.github/workflows/flutter.yml)) runs `flutter pub get`, `flutter analyze`, and `flutter test` on every PR and push affecting `mobile/**` or the workflow file.

## Decision Records (ADRs)

Product, privacy, and architecture decisions are documented with searchable tags in [`docs/adr/`](docs/adr/README.md):

- [0001](docs/adr/0001-initial-mitracircle-baseline.md) — Initial MitraCircle Baseline
- [0002](docs/adr/0002-chat-starters-safety-and-search-fallback.md) — Chat Starter Prompts, In-Chat Safety Menu, and Empty-Search Fallback
- [0004](docs/adr/0004-college-and-work-email-verification-badges.md) — College and Work Email Verification Badges
- [0007](docs/adr/0007-choose-flutter-and-supabase-for-mobile.md) — Choose Flutter and Supabase for the Production Mobile App
- [0008](docs/adr/0008-supabase-schema-and-rls-security-design.md) — Supabase Postgres Schema, RLS Security, Triggers, and Storage Design

Search decisions by topic with:

```bash
grep -rn "privacy" docs/adr/
```

## Contributing

1. Branch off `main` and open a PR for each focused change.
2. Keep `flutter analyze` and `flutter test` green.
3. Add or update an ADR in [`docs/adr/`](docs/adr/README.md) when changing product scope, privacy rules, schema, or architecture.
