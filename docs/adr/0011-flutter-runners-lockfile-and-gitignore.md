---
adr: "0011"
title: Track Flutter Runners and pubspec.lock While Ignoring Secrets and Local State
status: Accepted
date: 2026-12-24
tags:
  - mobile
  - frontend
  - backend
  - privacy
  - auth
  - performance
supersedes: null
superseded_by: null
---

# 0011 — Track Flutter Runners and `pubspec.lock` While Ignoring Secrets and Local State

- **Status:** Accepted
- **Date:** 2026-12-24
- **Tags:** `mobile`, `frontend`, `backend`, `privacy`, `auth`, `performance`
- **Deciders:** Ayush Nemmaniwar, Contributors

## Context

When we first migrated to Flutter ([ADR 0007](0007-choose-flutter-and-supabase-for-mobile.md)), generated runner folders (`mobile/android/`, `mobile/web/`), `mobile/pubspec.lock`, and `mobile/.gitignore` were left untracked locally while iterating quickly. As soon as we added platform-specific configuration (Android deep link `<intent-filter>`, `INTERNET` permission, `POST_NOTIFICATIONS`, `compileSdk = 37`, conditional Google Services plugin, and `-Xmx2G` Gradle heap) and prepared to work across multiple Macs, keeping those files untracked meant every new machine would lose working auth/push setup and drift on package versions.

Because the GitHub repository is **`PUBLIC`**, we also needed strict ignore rules so local Firebase configs, signing keys, and Supabase CLI state are never accidentally committed.

## Decision

1. **Commit standard Flutter runner files and lockfile:**
   - `mobile/android/` (including `AndroidManifest.xml` deep link + `INTERNET` + `POST_NOTIFICATIONS`, `compileSdk = 37`, conditional `google-services` plugin, and `-Xmx2G` Gradle heap friendly to 8 GB Macs).
   - `mobile/web/`, `mobile/pubspec.lock` (deterministic builds across machines & CI), `mobile/.gitignore`, `mobile/.metadata`, and `mobile/analysis_options.yaml` excludes (`build/**`, `android/**`, `web/**`).
2. **Keep secrets, platform SDK configs, and local tool state out of git** via root `.gitignore` and `mobile/.gitignore`:
   - `.env`, `.env.*`
   - Signing material: `*.keystore`, `*.jks`, `key.properties`, `*.p8`, `*.p12`, `*.cer`, `*.mobileprovision`
   - Firebase client config files: `google-services.json`, `GoogleService-Info.plist`
   - Supabase CLI local state: `supabase/.temp/`, `supabase/.branches/`
   - OS/editor/build artifacts: `.DS_Store`, `Thumbs.db`, `*.swp`, `*.log`, `.idea/`, `*.iml`, `local.properties`, `.gradle/`, `build/`, `.dart_tool/`

## Consequences

### Positive
- Any contributor or second Mac can clone, supply `--dart-define` keys (and optional `google-services.json`), and run immediately with working OAuth deep links and pinned dependencies.
- Zero risk of committing Android/iOS signing keys, Firebase service/client config files, or local machine paths (`local.properties`).
- `flutter analyze` stays clean without scanning generated platform folders.

### Negative / Trade-offs
- **New machines still need `google-services.json` locally** (via `firebase apps:sdkconfig ANDROID ...`) to receive FCM pushes — though builds still succeed without it thanks to the conditional plugin check in `build.gradle.kts`.
- **`mobile/ios/` is not committed yet** — will be generated and committed once built on a Mac with Xcode installed.

## Alternatives Considered
- **Keep `mobile/android/` and `mobile/web/` untracked forever:** Rejected — forces manual re-application of deep links, permissions, `compileSdk`, and desugaring on every clone.
- **Commit `google-services.json` to the public repo:** Rejected — keeping it gitignored keeps the public repo free of project-specific Firebase config and avoids scanner alerts.
