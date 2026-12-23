# MitraCircle Mobile (Flutter + Supabase)

Cross-platform Android/iOS mobile app built per **ADR 0007** (`Flutter + Supabase`) and incorporating all safety/UX decisions from ADRs `0001`–`0006`:

- **No exact km distances:** shows only plain area bands (`Same area`, `Nearby`, `Same city`).
- **Verification badges:** college/work email domain detection + `Verified profiles only` filter.
- **Anti-spam requests:** short intro note required + `3 requests/day` cap + one-tap starter chips.
- **Privacy controls:** `Everyone` / `Same college only` / `Women only` visibility + `Hide company until connected`.
- **Chat safety & starters:** 3 one-tap icebreaker chips + `Block` / `Report` menu inside chat.
- **Empty-search fallback:** shows broader nearby suggestions when strict filters return `0` results.

## Run Locally (Demo Mode — $0, no backend needed)

```bash
cd mobile
# Generate native android/ and ios/ folders once (preserves lib/, test/, pubspec.yaml)
flutter create --platforms=android,ios --project-name=mitracircle .
flutter pub get
flutter run
```

## Connect Supabase (Real Auth, Postgres, RLS & Realtime Chat)

1. Create a free project on [supabase.com](https://supabase.com).
2. Run [`../supabase/schema.sql`](../supabase/schema.sql) in the Supabase SQL Editor.
3. Launch with your project credentials:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
```

Without those flags, the app automatically runs in local **demo mode** with seeded Hyderabad/India mock profiles.

## Tests & Static Analysis

```bash
flutter analyze
flutter test
```
