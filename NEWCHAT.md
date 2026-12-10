# NEWCHAT — handoff for the next session

Read this first, then `docs/ARCHITECTURE.md` (code map). Update this file
at the end of every session (see CLAUDE.md "Session handoff").

## Current state (2026-12-10)

- Latest release: **v1.1.1+51** (Spotify sync removed). Previous: v1.0.0+49.
  v1.1.0+50 (Spotify sync) was deleted from GitHub (release and tag) at the
  maintainer's request; its code is still in git history (263f112, beada64).
  Next release: 1.1.2+52 / 1.2.0+52.
- ~36k lines of Dart (without generated code), 418 tests.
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
- `RemovedFeatures.cleanUp` (lib/core/settings/removed_features.dart)
  deletes Spotify leftovers (prefs + secure token) at startup.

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
- Spotify sync was removed for good in 1.1.1 (automated muted plays risk
  breaking Spotify's terms against inflating play counts). Do not re-add.
- Last.fm / ListenBrainz scrobbling was offered and declined for now.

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
- This cloud container has Go but **no Flutter**. It installs in ~2 min:
  download `flutter_linux_3.47.9-stable.tar.xz` from
  storage.googleapis.com/flutter_infra_release into the scratchpad, untar,
  put `flutter/bin` on PATH, `git config --global --add safe.directory '*'`.
- Maintainer prefers pushing straight to `main`, no pull requests.

## Maintainer

Writes Turkish (sometimes Azerbaijani); answer in that language, keep
repository content English. Releases without asking once checks pass
(CLAUDE.md "Releasing").

## Session log (newest first, keep it short)

- 2026-12-10: Removed Spotify sync (code, docs, strings, tests; startup
  cleanup of its data), deleted the v1.1.0 release and tag, released 1.1.1.
  Wrote Reddit post drafts and a Jellyfin clients-page entry (in chat).
- 2026-12-05: Website only (`docs/index.html`): darker light-mode accent
  (#4166d9, text contrast now ≥ 4.5:1) and the privacy line now says other
  services are contacted only when used. No app release (site-only change).
- 2026-12-04 (2): Spotify sync (Premium, user's own Client ID, chosen
  device muted); released 1.1.0.
- 2026-12-04 (1): Reviewed the app after 1.0.0, wrote `docs/ARCHITECTURE.md`,
  replaced `newplan.md` with this file, added the handoff rule to
  CLAUDE.md. No code changes.
- 2026-11-26 … 11-30: 1.0.0 released; release workflow swaps in the
  F-Droid build; website from `docs/`.
- 0.29.0 – 0.31.0: removals (song letters, house party, star map, Music
  DNA, share-with-someone, extra fonts, iOS CI), previous-button fix,
  quality presets, home shelves, settings search, Navidrome visible,
  What's new, welcome card, DB migration test, 50k perf test,
  tablet/landscape, accessibility, website.
