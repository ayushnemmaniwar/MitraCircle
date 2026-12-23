---
adr: "0003"
title: Hide Exact Distances and Use Plain Area Bands
status: Accepted
date: 2026-12-23
tags:
  - location
  - privacy
  - safety
  - data-minimization
  - discovery
  - filters
  - ui
  - women-safety
supersedes: null
superseded_by: null
---

# 0003 — Hide Exact Distances and Use Plain Area Bands

- **Status:** Accepted
- **Date:** 2026-12-23
- **Tags:** `location`, `privacy`, `safety`, `data-minimization`, `discovery`, `filters`, `ui`, `women-safety`
- **PR:** [#2](https://github.com/ayushnemmaniwar/MitraCircle/pull/2) (`feat/hide-exact-distance`)
- **Deciders:** Ayush Nemmaniwar, Contributors

## Context

In the baseline prototype ([ADR 0001](0001-initial-mitracircle-baseline.md)), the Search footnote promised *"We only show approximate distance — never exact locations,"* yet `ProfileCard`, `ProfileModal`, and the `Search` radius filter still displayed decimal distances like `2.1 km` and `1.4 km away`, plus `1/3/5/10/25 km` filters and `Distance` sort.

In our city-onboarding simulation, precise decimal distances made it easy for someone to narrow down a user's street or PG using just a few location checks—a major safety concern, especially for women relocating to a new city.

## Decision

Remove exact decimal `km` values from all user-facing screens and filters, and replace them with coarse plain-English area bands:

- Added `areaProximityLabel(user, other)` in `src/utils.ts` returning **`Same area`**, **`Nearby`**, or **`Same city`**.
- Updated `ProfileCard` and `ProfileModal` to show `Locality, City` plus the area band—never `X.X km`.
- Replaced `1/3/5/10/25 km` filter options with **`Same area`**, **`Nearby`**, and **`Same city`**, and renamed `Distance` sort to **`Same area first`**.
- Updated `Discovery radius` labels in `My Profile` and `ProfileForm` to **`Discovery range`** while staying backward-compatible with saved `localStorage` profiles.

## Consequences

### Positive
- UI behavior now matches the privacy promise truthfully.
- Significantly reduces the risk of strangers narrowing down someone's street or PG.
- Simpler, friendlier language (`Same area` / `Nearby`) instead of numeric distance tweaking.

### Negative / Trade-offs
- Users looking for someone specifically within walking distance (e.g. `< 1 km`) get a slightly broader match group.
- `distance` still exists inside mock profile objects internally for computing `Nearby` until a real backend replaces it with server-side area matching.

## Alternatives Considered

- **Round distances to whole numbers (e.g. `2 km`):** Rejected—still exposes enough precision across multiple queries to narrow down exact streets.
- **Remove location filtering completely:** Rejected—knowing whether someone is in the same part of a large city like Hyderabad matters for real-life meetups.
