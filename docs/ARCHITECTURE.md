# Architecture

A map of the code base so a new session does not have to read everything
again. Keep it short and update it when the structure changes.

## At a glance

- Flutter app (Android first; iOS code exists but is not built in CI, see
  `docs/IOS.md`). Flutter 3.47.9, Dart `^3.13.7`, package name `melody`,
  application id `io.github.engineer948.melody`.
- State: **Riverpod 3** with code generation (`@riverpod` / `@Riverpod`
  → `*.g.dart`). Models partly `freezed`. Navigation: **go_router**.
- Storage: **drift** (SQLite, vendored amalgamation in `third_party/sqlite`
  for F-Droid), `shared_preferences` for settings, `flutter_secure_storage`
  for tokens / Tailscale secrets.
- Audio: `just_audio` + `audio_service` (notification, lock screen,
  Android Auto), optional DLNA output.
- Native: Kotlin in `android/app/src/main/kotlin/.../melody/`, Go
  (Tailscale `tsnet` via gomobile) in `native/tailscale/`.
- Lint: `very_good_analysis` (public members need doc comments).
- Languages: `lib/l10n/app_en.arb` (template), `app_tr.arb`, `app_az.arb`;
  use `context.l10n.<key>` (`lib/l10n/l10n.dart`).

## Layers (`lib/`)

```
lib/
  main.dart            startup: prefs, DB, accounts, Tailscale bootstrap,
                       ProviderContainer overrides, audio handler, widgets
  app.dart             MaterialApp.router, theme, locale
  core/                app-wide plumbing, no feature logic
    config/            AppConfig (breakpoints...), FeatureFlags (sources)
    device/            ClientIdentity (device id, version)
    errors/            Failure + Result<T> (no exceptions across layers)
    logging/           AppLogger
    network/           dio client, failure mapping, tailnet address
    router/            app_router.dart (routes), app_routes.dart (paths
                       + navigation helpers)
    settings/          preferencesProvider, theme / locale controllers
    theme/             AppTheme, fonts, dynamic colours
    widgets/           shared widgets (artwork, empty state, large title)
  domain/              pure Dart: models and logic, no Flutter UI
    models/            media.dart (Track, Album, Artist...), server.dart
    repositories/      MusicSource (+ SourceCapabilities), ServerConnector
    lyrics/ playlists/ recommendation/ share/ social/ stats/ spotify/
  data/                implementations and storage
    db/                AppDatabase (drift, schemaVersion 4)
    sources/           jellyfin/ (main), subsonic/, emby/, local/,
                       radio/, lrclib/ (lyrics)
    spotify/           Spotify sync: auth (PKCE), Web API, settings
    repositories/      source_factory, library_repository, catalog_cache,
                       account_store, token_store
    downloads/ history/ places/ dlna/ tailnet/ backup/
  player/              playback core (not UI)
    player_controller  queue + engine, the central Riverpod notifier
    audio_engine, just_audio_engine, dlna_engine, output_controller
    play_queue, queue_store, stream_cache, auto_queue (Auto DJ)
    media_session (audio_service), media_browser (Android Auto tree),
    home_widget, carplay_bridge, history_recorder, playback_reporter
    spotify_mirror     repeats playback on Spotify (docs/SPOTIFY.md)
    *_settings.dart    playback / streaming / listening settings,
                       quality_preset
  features/<name>/     UI per feature: screens, widgets, providers
    auth home library album artist genre playlist search player lyrics
    downloads settings stats share social tailnet shell spotify
```

Dependency direction: `features → player/data → domain → core`. Domain
code does not import Flutter widgets or `data/`.

## Key concepts

- **MusicSource** (`domain/repositories/music_source.dart`): the interface
  every backend implements (albums, artists, tracks, search, stream URLs,
  favourites, playlists, lyrics...). `SourceCapabilities` tells the UI what
  to hide. New backends go in `data/sources/<name>/` and are wired in
  `data/repositories/source_factory.dart`.
- **FeatureFlags** (`core/config/feature_flags.dart`): which `SourceType`s
  the UI offers (`--dart-define=ENABLED_SOURCES=...`, default Jellyfin +
  Subsonic). Emby, local and radio are compiled in but hidden.
- **Session**: `features/auth/session_controller.dart` holds accounts and
  the active one; the router redirects to `/connect` when nobody is
  signed in (`sessionRedirect`).
- **activeSourceProvider**: the MusicSource of the active account; most
  feature providers read it.
- **Results**: data calls return `Result<T>` (`core/errors/result.dart`)
  with a `Failure`; UI shows `FailureView`.
- **Catalog cache**: `catalog_cache.dart` keeps lists/items in the
  `CachedItems` / `CachedLists` tables for offline and fast start.

## Navigation

`core/router/app_router.dart`: `StatefulShellRoute.indexedStack` with
three tabs (`/home`, `/search`, `/library`; rail on wide screens, see
`features/shell/app_shell.dart`). Each tab nests `album/:id`,
`artist/:id`, `genre/:id`, `playlist/:id`, `smart/:id`, `settings`,
`stats` (`life`, `wrap/:year`); settings is `/home/settings`. Outside the shell: `/player` (+
`queue`) and `/connect` (+ `tailnet`, `login`). Add paths to
`app_routes.dart` and use its helpers to navigate.

## Database (drift)

Tables in `data/db/app_database.dart`: `Accounts`, `CachedItems`,
`CachedLists`, `PlayHistory`, `Downloads`, `SongNotes`. `schemaVersion`
is 4. Changing a table: bump `schemaVersion`, add a migration step, run
`dart run build_runner build`; `test/data/database_migration_test.dart`
checks that every old version migrates to the fresh schema.

## Settings pattern

A settings object is an immutable class with `toJson` / `fromJson`,
stored as JSON in SharedPreferences by a `@Riverpod(keepAlive: true)`
controller (example: `player/playback_settings.dart`). The UI section
lives in `features/settings/widgets/<x>_section.dart` and is listed in
`settings_screen.dart` `_sections` (title + search keywords). Backup /
restore (`data/backup/settings_backup.dart`) copies every preference key
except the excluded prefixes (secrets, device id, Tailscale), so new keys
are backed up automatically.

## Android native (Kotlin)

`MainActivity.kt` registers method channels: `LocalMedia` (device files),
`Places` (opt-in location/photos for "Soundtrack of your life"),
`StoryVideo` (share videos), `VoiceBands` (vocal analysis for lyrics
auto-timing), `NowPlayingWidget`, `TailscaleChannel` (only in the
`tailscale` flavor; `notailscale` has a stub).

## Tailscale

`native/tailscale/` (Go, `tsnet`) builds an AAR via
`tool/build_tailscale.sh`; Dart side `data/tailnet/` and
`features/tailnet/`. Invite codes let friends join without the Tailscale
app. Security rules: `docs/TAILSCALE.md` (must stay intact).

## Tests (`test/`)

Mirrors `lib/`: `core/ data/ domain/ features/ player/`, plus
`helpers/` (fakes: `fakes.dart`, `fake_engine.dart`, `pump_app.dart` to
pump a widget with overrides), `fixtures/jellyfin/` (JSON),
`perf/big_library_test.dart` (50k songs). Widget tests use `pumpApp`.

## CI / release

- `.github/workflows/ci.yml`: generated code up to date, `dart format`,
  `flutter analyze`, `flutter test`; Go vet/test + license check.
- `release.yml` (manual, on `main`): builds APKs and publishes, then builds
  the universal APK in F-Droid's image, signs it and swaps it in.
- `fdroid-build.yml`: reproducibility check. Recipe:
  `docs/fdroid/io.github.engineer948.melody.yml`, notes `docs/FDROID.md`.
- Website: `docs/index.html` (GitHub Pages from `main` `/docs`).

## Adding a feature: checklist

1. Domain logic in `domain/` (pure, unit-tested), I/O in `data/`.
2. Provider(s) with `@riverpod`; run `dart run build_runner build`.
3. UI in `features/<name>/`; route in `app_routes.dart` /
   `app_router.dart` if it is a screen.
4. Strings in all three ARBs (`flutter gen-l10n`).
5. Settings? follow the settings pattern above; add search keywords.
6. Tests under `test/` mirroring the path.
7. New dependency: permissive license, no Google services, add to
   `THIRD_PARTY_LICENSES.md`.
8. Update this file and `NEWCHAT.md`.
