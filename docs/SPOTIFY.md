# Spotify sync

Optional (Settings → Spotify). While it is on, every play, pause, seek and
skip in Melody is repeated on a Spotify Connect device, so the songs show
up in the user's Spotify history and statistics. Melody stays the one that
is heard; the Spotify device can be muted.

## Why it works this way

- Spotify has no API to log a play ("scrobble"). A play only counts when
  Spotify itself plays the song, so Melody tells a Spotify device to play
  the same song through the Web API.
- Playback control (`/me/player/*`) needs **Spotify Premium**. Since
  February 2026 a developer-mode app also needs a Premium owner and is
  limited to 5 users; extended quota is for large companies only. So
  every user registers **their own** app on the Spotify developer
  dashboard and enters its Client ID (no client secret, PKCE). The screen
  guides through it.
- The browser returns to `http://127.0.0.1:43987/callback`, a small local
  server inside Melody (`SpotifyCallbackServer`). This is the Redirect URI
  the user adds to their app. No native code, no Spotify SDK, so the
  F-Droid build is unaffected (the recipe lists it under `NonFreeNet`).
- Two apps cannot play on the same phone at once (audio focus), so the
  Spotify device should be another one: a computer, the web player or an
  old phone. Melody sets its volume to 0 when a song starts (option), if
  the device allows it.
- No free-account path was found: the Android media session control
  fights over audio focus and plays ads, and the App Remote SDK needs the
  same Premium Client ID and is closed source.

## Code

- `lib/domain/spotify/spotify_match.dart`: normalising titles, search
  queries (`track:… artist:…`, then a loose one) and scoring (title,
  artist, length).
- `lib/data/spotify/spotify_auth.dart`: PKCE, authorize URL, token
  exchange / refresh, token in secure storage, loopback callback server.
- `lib/data/spotify/spotify_api.dart`: Web API client (me, devices,
  search, play, pause, seek, volume) and error mapping.
- `lib/data/spotify/spotify_settings.dart`: settings (`spotify.settings`),
  match cache (`spotify.matches`, not backed up), `SpotifySession` (keeps
  the token valid) and the providers.
- `lib/player/spotify_mirror.dart`: listens to `playerControllerProvider`;
  the latest command wins (play URI at position / pause / seek). A seek is
  noticed by a jump in position on a 1 s tick. Status for the UI in
  `spotifyMirrorStateProvider`. Started in `main.dart`.
- `lib/features/spotify/`: connect / disconnect, device list, the screen
  (`/…/settings/spotify`).
- Tests: `test/domain/spotify_match_test.dart`,
  `test/data/spotify_test.dart`, `test/player/spotify_mirror_test.dart`,
  `test/features/spotify/`, fake API in `test/helpers/fake_spotify.dart`.

## Limits

- Songs not found on Spotify are skipped (Spotify is paused for them).
- Spotify may treat muted, automatic plays as unusual activity; the
  screen says so.
- If Spotify's version of a song is shorter, Spotify may start its own
  autoplay for a few seconds until Melody moves on.
