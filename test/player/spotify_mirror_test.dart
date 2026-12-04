import 'package:flutter_test/flutter_test.dart';
import 'package:melody/data/spotify/spotify_api.dart';
import 'package:melody/data/spotify/spotify_settings.dart';
import 'package:melody/domain/spotify/spotify_match.dart';
import 'package:melody/player/play_queue.dart';
import 'package:melody/player/player_state.dart';
import 'package:melody/player/spotify_mirror.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_spotify.dart';
import '../helpers/fakes.dart';

void main() {
  late FakeSpotifyApi api;
  late SpotifySettings settings;
  late Duration position;
  late DateTime now;
  late List<SpotifyMirrorStatus> statuses;
  late SpotifyMirror mirror;
  late SpotifyMatchCache cache;
  final queue = PlayQueue.of([
    makeTrack('t0', title: 'First'),
    makeTrack('t1', title: 'Second'),
  ]);

  SpotifyTrack hit(String name) => SpotifyTrack(
    uri: 'spotify:track:$name',
    name: name,
    artists: const ['Sezen'],
    duration: const Duration(minutes: 3, seconds: 5),
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    cache = SpotifyMatchCache(await SharedPreferences.getInstance());
    api = FakeSpotifyApi(catalog: [hit('First'), hit('Second')]);
    settings = const SpotifySettings(enabled: true, deviceId: 'pc');
    position = Duration.zero;
    now = DateTime(2026, 12, 4, 12);
    statuses = [];
    mirror = SpotifyMirror(
      api: () => api,
      cache: cache,
      settings: () => settings,
      position: () => position,
      report: statuses.add,
      clock: () => now,
    );
  });

  test('plays, pauses, resumes and skips along', () async {
    mirror.onState(PlayerState(queue: queue, playing: true));
    await mirror.idle;
    position = const Duration(seconds: 40);
    mirror.onState(PlayerState(queue: queue));
    await mirror.idle;
    mirror.onState(PlayerState(queue: queue, playing: true));
    await mirror.idle;
    position = Duration.zero;
    mirror.onState(PlayerState(queue: queue.jumpTo(1), playing: true));
    await mirror.idle;
    expect(api.commands, [
      'play spotify:track:First @0 on pc',
      'volume 0',
      'pause on pc',
      'play spotify:track:First @40 on pc',
      'volume 0',
      'play spotify:track:Second @0 on pc',
      'volume 0',
    ]);
    expect(statuses.last.playing, 'Second');
  });

  test('a song is searched only once', () async {
    mirror.onState(PlayerState(queue: queue, playing: true));
    await mirror.idle;
    mirror.onState(PlayerState(queue: queue));
    await mirror.idle;
    mirror.onState(PlayerState(queue: queue, playing: true));
    await mirror.idle;
    expect(api.searches, hasLength(1));
    expect(cache.uri('t0'), 'spotify:track:First');
  });

  test('a song not on Spotify pauses Spotify and is reported', () async {
    api.catalog = [];
    mirror.onState(PlayerState(queue: queue, playing: true));
    await mirror.idle;
    expect(api.searches, hasLength(2)); // Strict, then loose.
    expect(api.commands, ['pause on pc']);
    expect(statuses.single.unmatched, 'First');
  });

  test('a jump in position is sent as a seek', () async {
    settings = const SpotifySettings(enabled: true, mute: false);
    mirror.onState(PlayerState(queue: queue, playing: true));
    await mirror.idle;
    now = now.add(const Duration(seconds: 1));
    position = const Duration(seconds: 1);
    mirror.tick(); // Normal progress.
    now = now.add(const Duration(seconds: 1));
    position = const Duration(seconds: 90);
    mirror.tick(); // The user seeked.
    await mirror.idle;
    expect(api.commands, ['play spotify:track:First @0 on null', 'seek @90']);
  });

  test('does nothing while switched off', () async {
    settings = const SpotifySettings();
    mirror
      ..onState(PlayerState(queue: queue, playing: true))
      ..tick();
    await mirror.idle;
    expect(api.commands, isEmpty);
  });

  test('errors are reported; a device without volume control too', () async {
    api.volumeError = const SpotifyException(SpotifyError.volumeUnsupported);
    mirror.onState(PlayerState(queue: queue, playing: true));
    await mirror.idle;
    expect(statuses.last.playing, 'First');
    expect(statuses.last.error, SpotifyError.volumeUnsupported);

    api.failNext = const SpotifyException(SpotifyError.premiumRequired);
    mirror.onState(PlayerState(queue: queue));
    await mirror.idle;
    expect(statuses.last.error, SpotifyError.premiumRequired);
  });

  test('stop pauses Spotify', () async {
    mirror.stop();
    await mirror.idle;
    expect(api.commands, ['pause on pc']);
  });
}
