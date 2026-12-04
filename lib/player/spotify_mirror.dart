import 'dart:async';

import 'package:melody/data/spotify/spotify_api.dart';
import 'package:melody/data/spotify/spotify_settings.dart';
import 'package:melody/domain/models/media.dart';
import 'package:melody/domain/spotify/spotify_match.dart';
import 'package:melody/player/player_controller.dart';
import 'package:melody/player/player_state.dart';
import 'package:meta/meta.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'spotify_mirror.g.dart';

/// What the Spotify mirror did last, for the settings screen.
@immutable
class SpotifyMirrorStatus {
  /// Creates a status.
  const SpotifyMirrorStatus({this.error, this.unmatched, this.playing});

  /// Last error, if the last command failed.
  final SpotifyError? error;

  /// Title of the last song that is not on Spotify.
  final String? unmatched;

  /// Title of the song Spotify was last told to play.
  final String? playing;
}

/// Latest [SpotifyMirrorStatus].
@Riverpod(keepAlive: true)
class SpotifyMirrorState extends _$SpotifyMirrorState {
  @override
  SpotifyMirrorStatus build() => const SpotifyMirrorStatus();

  /// Replaces the status.
  // A notifier method keeps the state private to the notifier.
  // ignore: use_setters_to_change_properties
  void set(SpotifyMirrorStatus status) => state = status;
}

/// Repeats what Melody plays on Spotify: the same song, play, pause, seek
/// and skip, so it shows up in the Spotify account's history and
/// statistics. Melody stays the one that is heard; the Spotify device
/// can be muted.
class SpotifyMirror {
  /// Creates the mirror.
  SpotifyMirror({
    required this.api,
    required this.cache,
    required this.settings,
    required this.position,
    required this.report,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// Spotify Web API.
  final SpotifyApi Function() api;

  /// Known song matches.
  final SpotifyMatchCache cache;

  /// Current settings.
  final SpotifySettings Function() settings;

  /// Melody's playback position.
  final Duration Function() position;

  /// Receives the outcome of every command.
  final void Function(SpotifyMirrorStatus status) report;

  final DateTime Function() _clock;

  /// A jump larger than this between ticks counts as a seek.
  static const seekThreshold = Duration(seconds: 3);

  int? _uid;
  Track? _track;
  bool _playing = false;
  double _speed = 1;
  Duration _markPosition = Duration.zero;
  DateTime? _markAt;

  Future<void> Function()? _pending;
  Future<void>? _draining;

  /// Finishes when every queued command has been sent; for tests.
  @visibleForTesting
  Future<void> get idle => _draining ?? Future.value();

  /// Feeds the next player state; [force] sends it even if unchanged
  /// (after the mirror was switched on or the device changed).
  void onState(PlayerState state, {bool force = false}) {
    if (!settings().enabled) {
      _uid = null;
      return;
    }
    final entry = state.queue.current;
    final changedTrack = entry?.uid != _uid;
    final changedPlaying = state.playing != _playing;
    _speed = state.speed;
    if (!force && !changedTrack && !changedPlaying) return;
    _uid = entry?.uid;
    _track = entry?.track;
    _playing = state.playing;
    _mark();
    final track = _track;
    if (track != null && _playing) {
      _enqueue(() => _start(track));
    } else {
      _enqueue(_pause);
    }
  }

  /// Checks for a seek; call about once a second.
  void tick() {
    if (!settings().enabled || !_playing || _track == null) return;
    final at = _markAt;
    final now = _clock();
    final actual = position();
    if (at != null) {
      final elapsed = now.difference(at) * _speed;
      final expected = _markPosition + elapsed;
      if ((actual - expected).abs() > seekThreshold) {
        _enqueue(() => _seek(actual));
      }
    }
    _markPosition = actual;
    _markAt = now;
  }

  /// Stops Spotify, e.g. when the mirror is switched off.
  void stop() {
    _uid = null;
    _track = null;
    _playing = false;
    _enqueue(_pause);
  }

  void _mark() {
    _markPosition = position();
    _markAt = _clock();
  }

  /// Only the latest command matters: each one sets the whole state.
  void _enqueue(Future<void> Function() command) {
    _pending = command;
    _draining ??= _drain().whenComplete(() => _draining = null);
  }

  Future<void> _drain() async {
    while (_pending != null) {
      final command = _pending!;
      _pending = null;
      try {
        await command();
      } on SpotifyException catch (e) {
        report(SpotifyMirrorStatus(error: e.error));
      } on Object {
        report(const SpotifyMirrorStatus(error: SpotifyError.other));
      }
    }
  }

  String? get _device => settings().deviceId;

  Future<void> _start(Track track) async {
    final uri = await _match(track);
    if (uri == null) {
      await api().pause(deviceId: _device);
      report(SpotifyMirrorStatus(unmatched: track.title));
      return;
    }
    await api().play(uri, position(), deviceId: _device);
    var status = SpotifyMirrorStatus(playing: track.title);
    if (settings().mute) {
      try {
        await api().volume(0, deviceId: _device);
      } on SpotifyException catch (e) {
        if (e.error != SpotifyError.volumeUnsupported) rethrow;
        status = SpotifyMirrorStatus(
          playing: track.title,
          error: SpotifyError.volumeUnsupported,
        );
      }
    }
    report(status);
  }

  Future<void> _pause() => api().pause(deviceId: _device);

  Future<void> _seek(Duration to) => api().seek(to, deviceId: _device);

  Future<String?> _match(Track track) async {
    if (cache.has(track.id)) return cache.uri(track.id);
    var found = SpotifyMatcher.best(
      track,
      await api().search(SpotifyMatcher.query(track)),
    );
    found ??= SpotifyMatcher.best(
      track,
      await api().search(SpotifyMatcher.looseQuery(track)),
    );
    await cache.put(track.id, found?.uri);
    return found?.uri;
  }
}

/// Mirrors playback to Spotify while it is switched on in the settings.
@Riverpod(keepAlive: true)
SpotifyMirror spotifyMirror(Ref ref) {
  final mirror = SpotifyMirror(
    api: () => ref.read(spotifyApiProvider),
    cache: ref.watch(spotifyMatchCacheProvider),
    settings: () => ref.read(spotifySettingsControllerProvider),
    position: () => ref.read(audioEngineProvider).position,
    report: (status) {
      if (ref.mounted) {
        ref.read(spotifyMirrorStateProvider.notifier).set(status);
      }
    },
  );
  final timer = Timer.periodic(
    const Duration(seconds: 1),
    (_) => mirror.tick(),
  );
  ref
    ..listen(
      playerControllerProvider,
      (_, state) => mirror.onState(state),
      fireImmediately: true,
    )
    ..listen(spotifySettingsControllerProvider, (previous, next) {
      if ((previous?.enabled ?? false) && !next.enabled) {
        mirror.stop();
        return;
      }
      if (next.enabled &&
          (!(previous?.enabled ?? false) ||
              previous?.deviceId != next.deviceId)) {
        mirror.onState(ref.read(playerControllerProvider), force: true);
      }
    })
    ..onDispose(timer.cancel);
  return mirror;
}
