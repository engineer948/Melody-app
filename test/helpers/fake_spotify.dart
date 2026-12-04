import 'package:melody/data/spotify/spotify_api.dart';
import 'package:melody/domain/spotify/spotify_match.dart';

/// [SpotifyApi] that records commands and answers from fixed data.
class FakeSpotifyApi implements SpotifyApi {
  /// Creates the fake.
  FakeSpotifyApi({
    this.catalog = const [],
    this.deviceList = const [],
    this.profile = const SpotifyProfile(name: 'Aylin', product: 'premium'),
  });

  /// Tracks every search can find.
  List<SpotifyTrack> catalog;

  /// Devices returned by [devices].
  List<SpotifyDevice> deviceList;

  /// Profile returned by [me].
  SpotifyProfile profile;

  /// Commands in order, e.g. `play spotify:track:1 @0 on dev`.
  final List<String> commands = [];

  /// Queries searched.
  final List<String> searches = [];

  /// Thrown by the next playback command, if set.
  SpotifyException? failNext;

  /// Thrown by [volume], if set.
  SpotifyException? volumeError;

  void _check() {
    final error = failNext;
    failNext = null;
    if (error != null) throw error;
  }

  @override
  Future<SpotifyProfile> me() async => profile;

  @override
  Future<List<SpotifyDevice>> devices() async => deviceList;

  @override
  Future<List<SpotifyTrack>> search(String query, {int limit = 5}) async {
    searches.add(query);
    return catalog;
  }

  @override
  Future<void> play(String uri, Duration position, {String? deviceId}) async {
    _check();
    commands.add('play $uri @${position.inSeconds} on $deviceId');
  }

  @override
  Future<void> pause({String? deviceId}) async {
    _check();
    commands.add('pause on $deviceId');
  }

  @override
  Future<void> seek(Duration position, {String? deviceId}) async {
    _check();
    commands.add('seek @${position.inSeconds}');
  }

  @override
  Future<void> volume(int percent, {String? deviceId}) async {
    if (volumeError case final error?) throw error;
    commands.add('volume $percent');
  }
}
