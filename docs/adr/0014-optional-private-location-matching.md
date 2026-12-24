---
adr: "0014"
title: Optional Private Location Matching
status: Accepted
date: 2026-12-24
tags:
  - location
  - privacy
  - safety
  - discovery
  - filters
  - backend
  - data-minimization
supersedes: null
superseded_by: null
---

# 0014 — Optional Private Location Matching

- **Status:** Accepted
- **Date:** 2026-12-24
- **Tags:** `location`, `privacy`, `safety`, `discovery`, `filters`, `backend`, `data-minimization`
- **Deciders:** Ayush Nemmaniwar, Contributors

## Context

City and manually selected locality are not precise enough for users who want to find peers nearby. Requiring location access or exposing exact coordinates would conflict with MitraCircle's privacy-first design.

This makes a limited exception to the earlier decision against storing coordinates for radius search ([ADR 0008](0008-supabase-schema-and-rls-security-design.md)): coordinates may be stored only for users who explicitly opt in, and remain unavailable through profile reads and direct client table access. The rest of ADR 0008's profile, visibility, and RLS protections remain in force.

## Decision

1. After first-time profile setup, request foreground location permission. On a later explicit login, retry the native request only if permission is still denied; do not prompt on ordinary app startup or override a Profile opt-out when OS permission is already granted. Location matching remains optional and can be changed later in Profile. There is no background tracking.
2. When enabled, exact coordinates are stored only in `app_private.profile_locations`. The table has no direct client access; authenticated RPCs save/delete a user's own location and return rounded distance bands plus relative ordering, never coordinates or numeric distances.
3. Matching is calculated server-side for visible, same-city profiles, respecting audience visibility and blocks. Both users must have opted in for a distance band; otherwise the app falls back to manually selected city/locality.
4. Use these internal thresholds and user-facing labels:
   - `Within 4 km`: up to 4 km
   - `Within 7 km`: over 4 km and up to 7 km
   - `Within 10 km`: over 7 km and up to 10 km
   - Outside 10 km, fall back to locality/city matching.
5. Users can explicitly update or disable location matching. Disabling it deletes the stored coordinates.
6. Discover currently lists all visible profiles, independent of distance range. When location matching is enabled, it ranks profiles with returned distance bands first and displays those bands; other profiles have no distance label. Distance filters can be added later. Search retains its explicit area filters.

## Consequences

### Positive
- Nearby matching is more precise for users who opt in without making location sharing a requirement.
- Exact coordinates are not available through public profile reads or direct client table queries.
- Users without location data retain the existing city/locality-based experience.

### Negative / Trade-offs
- The service retains sensitive coordinates while location matching is enabled; users must be told this clearly and have a working delete/opt-out control.
- Users without location matching enabled receive only coarse locality-based matching.
- Location permission behavior must be validated on each supported platform.

## Alternatives Considered
- **Make location mandatory:** Rejected — permission denial would block discovery and reduce user choice.
- **Expose coordinates or exact distances in profiles:** Rejected — unnecessarily reveals sensitive location data.
- **Use postal codes only:** Rejected — postal-code areas vary in size and do not provide reliable distance thresholds.
- **Track location in the background:** Rejected — unnecessary for nearby discovery and more invasive.
