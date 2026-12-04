# NEWCHAT — handoff for the next session

Read this first, then `docs/ARCHITECTURE.md` (code map). Update this file
at the end of every session (see CLAUDE.md "Session handoff").

## Current state (2026-12-04)

- `main` = `3f0877b`. Latest release: **v1.0.0+49**
  (https://github.com/engineer948/Melody-app/releases/tag/v1.0.0).
  Next release: 1.0.1+50 / 1.1.0+50.
- Working tree clean; ~34k lines of Dart (without generated code).
- Sources offered: Jellyfin (main) and Navidrome / Subsonic. Emby, local
  files and radio are compiled in but hidden (`FeatureFlags`).
- Features: library browsing, search, favourites, (smart) playlists + M3U,
  offline downloads, quality presets, synced lyrics with auto timing,
  equalizer / ReplayGain / crossfade / sleep timer / Auto DJ, Android Auto,
  home widget, DLNA output, statistics + Year in Review, "Soundtrack of
  your life" (opt-in places/photos), song notes, share as story picture /
  clip / video, listen together (Jellyfin SyncPlay), built-in Tailscale
  with invite codes, configurable home shelves, settings search, What's
  new card, welcome card, tablet/landscape layout, accessibility labels.
- The maintainer is about to add a **new feature** (not described yet).

## Open items

- F-Droid resubmission around **2027-02-11** (fdroiddata MR !58809 was
  closed: app younger than 3 months). Recipe is ready and points at
  1.0.0; update `docs/fdroid/io.github.engineer948.melody.yml` to the
  newest release before resubmitting.
- GitHub Pages: maintainer must choose branch `main`, folder `/docs` once
  in Settings → Pages (not confirmed yet).
- Later (maintainer): song letters and house party back in a new form
  (removed in 0.29.0, commit `d30b802`).
- Ideas not done: translations through Hosted Weblate.

## Release notes for whoever releases

- Release workflow (`release.yml`, run on `main`): `release` builds and
  publishes (~12 min) → `fdroid` builds the universal APK in F-Droid's
  image (~12 min) → `fdroid-publish` signs it and replaces
  `melody-<version>.apk` + `SHA256SUMS.txt`.
- If "Publish release" fails with HTTP 403 "Resource not accessible by
  integration": dispatch a **new** run instead of re-running. NDK download
  is flaky: re-run failed jobs.
- Our signing cert SHA-256:
  `28a0ba96918e8a33a3f168b94a41611439b201f380f9e907129cf0504d6342c6`.
- This cloud container has Go but **no Flutter**: install it or rely on CI
  for `flutter analyze` / `flutter test`.

## Maintainer

Writes Turkish (sometimes Azerbaijani); answer in that language, keep
repository content English. Releases without asking once checks pass
(CLAUDE.md "Releasing").

## Session log (newest first, keep it short)

- 2026-12-04: Reviewed the app after 1.0.0, wrote `docs/ARCHITECTURE.md`,
  replaced `newplan.md` with this file, added the handoff rule to
  CLAUDE.md. No code changes.
- 2026-11-26 … 11-30: 1.0.0 released; release workflow swaps in the
  F-Droid build; website from `docs/`.
- 0.29.0 – 0.31.0: removals (song letters, house party, star map, Music
  DNA, share-with-someone, extra fonts, iOS CI), previous-button fix,
  quality presets, home shelves, settings search, Navidrome visible,
  What's new, welcome card, DB migration test, 50k perf test,
  tablet/landscape, accessibility, website.
