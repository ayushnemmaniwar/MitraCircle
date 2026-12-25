# MitraCircle (Flutter + Supabase)

Cross-platform Android, iOS, and web app built per **ADR 0007** (`Flutter + Supabase`) and incorporating all safety/UX decisions from ADRs `0001`–`0006`:

- **Discover:** shows all visible profiles regardless of location opt-in; opted-in nearby matches are ranked by distance and show rounded bands (`Within 4 km`, `Within 7 km`, and `Within 10 km`), while other profiles have no distance label.
- **Verification badges:** college/work email domain detection + `Verified profiles only` filter.
- **Anti-spam requests:** short intro note required + one-tap starter chips.
- **Privacy controls:** `Everyone` / `Same college only` / `Women only` visibility + `Hide company until connected`.
- **Optional location matching:** request foreground location permission after first-time profile setup; on a later explicit login, retry the native request only if permission is still denied. Normal app launches do not prompt, and an existing OS grant does not override a Profile opt-out. Coordinates remain private and matching returns rounded distance bands, never exact distances. An optional pincode is stored privately and can match people in the same postal area without showing the code.
- **Chat safety & starters:** 3 one-tap icebreaker chips + `Block` / `Report` menu inside chat.
- **Empty-search fallback:** shows broader nearby suggestions when strict filters return `0` results.

## Run Locally (Demo Mode — $0, no backend needed)

```bash
cd mobile
# Generate the platform runners you need once (preserves lib/, test/, pubspec.yaml)
flutter create --platforms=android,ios,web --project-name=mitracircle .
flutter pub get
flutter run -d chrome --dart-define=MOCK_DATA_PREVIEW=true
```

For an iPhone, run `flutter run -d <device-id> --dart-define=MOCK_DATA_PREVIEW=true`.
Find the device ID with `flutter devices`. Do not pass Supabase credentials for this preview.

This explicit preview flag opens seeded sample profiles without signing in or
connecting to Supabase. Changes are temporary and reset when the app reloads.
It does not change the real authentication flow. To enable real sign-up and
login, provide both Supabase values when building:

```bash
flutter build web \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_KEY
```

## Connect Supabase (Real Auth, Postgres, RLS & Realtime Chat)

1. Create a free project on [supabase.com](https://supabase.com).
2. Run [`../supabase/schema.sql`](../supabase/schema.sql), then the [location matching](../supabase/migrations/20261224110000_optional_location_matching.sql), [4/7/10 km bands](../supabase/migrations/20261224164500_location_distance_bands_4_7_10.sql), [private pincode matching](../supabase/migrations/20261224203500_optional_private_pincode_matching.sql), and [previous employers](../supabase/migrations/20261225131000_previous_employers.sql) migrations in order, in the Supabase SQL Editor.
3. Launch with your project credentials:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
```

Without Supabase credentials or `MOCK_DATA_PREVIEW=true`, the app shows the
authentication screen and does not open the seeded profiles.

Location matching is available on Android, iOS, and web after applying the migrations. Android declares coarse and fine location permissions, and iOS includes `NSLocationWhenInUseUsageDescription`. Web geolocation requires browser permission and a secure context (localhost or HTTPS).

## Tests & Static Analysis

```bash
flutter analyze
flutter test
```
