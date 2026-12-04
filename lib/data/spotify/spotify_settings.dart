import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:melody/core/settings/preferences.dart';
import 'package:melody/data/spotify/spotify_api.dart';
import 'package:melody/data/spotify/spotify_auth.dart';
import 'package:meta/meta.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'spotify_settings.g.dart';

/// How Melody mirrors playback to Spotify.
@immutable
class SpotifySettings {
  /// Creates the settings.
  const SpotifySettings({
    this.enabled = false,
    this.clientId = '',
    this.deviceId,
    this.deviceName,
    this.mute = true,
  });

  /// Restores settings saved with [toJson].
  factory SpotifySettings.fromJson(Map<String, dynamic> json) =>
      SpotifySettings(
        enabled: json['enabled'] as bool? ?? false,
        clientId: json['clientId'] as String? ?? '',
        deviceId: json['deviceId'] as String?,
        deviceName: json['deviceName'] as String?,
        mute: json['mute'] as bool? ?? true,
      );

  /// Whether every play, pause, seek and skip is repeated on Spotify.
  final bool enabled;

  /// Client id of the user's own app on the Spotify developer dashboard.
  final String clientId;

  /// Spotify Connect device that plays along; null = the active one.
  final String? deviceId;

  /// Name of [deviceId], for display.
  final String? deviceName;

  /// Whether the device's volume is set to 0 when a song starts.
  final bool mute;

  /// Returns a copy with the given fields replaced.
  SpotifySettings copyWith({
    bool? enabled,
    String? clientId,
    String? deviceId,
    String? deviceName,
    bool clearDevice = false,
    bool? mute,
  }) => SpotifySettings(
    enabled: enabled ?? this.enabled,
    clientId: clientId ?? this.clientId,
    deviceId: clearDevice ? null : deviceId ?? this.deviceId,
    deviceName: clearDevice ? null : deviceName ?? this.deviceName,
    mute: mute ?? this.mute,
  );

  /// Serialises the settings.
  Map<String, dynamic> toJson() => {
    'enabled': enabled,
    'clientId': clientId,
    'deviceId': ?deviceId,
    'deviceName': ?deviceName,
    'mute': mute,
  };
}

/// Holds and persists [SpotifySettings].
@Riverpod(keepAlive: true)
class SpotifySettingsController extends _$SpotifySettingsController {
  /// Preference key.
  static const key = 'spotify.settings';

  @override
  SpotifySettings build() {
    final raw = ref.watch(preferencesProvider).getString(key);
    if (raw == null) return const SpotifySettings();
    try {
      return SpotifySettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      return const SpotifySettings();
    }
  }

  /// Applies [change] and saves the result.
  Future<void> update(
    SpotifySettings Function(SpotifySettings current) change,
  ) async {
    state = change(state);
    await ref.read(preferencesProvider).setString(key, jsonEncode(state));
  }
}

/// Remembers which Spotify track belongs to which Melody track, so a song
/// is searched only once. An empty value means "not on Spotify".
class SpotifyMatchCache {
  /// Creates the cache.
  SpotifyMatchCache(this._prefs);

  final SharedPreferences _prefs;

  /// Preference key.
  static const key = 'spotify.matches';

  /// Oldest entries are dropped beyond this many.
  static const maxEntries = 3000;

  Map<String, String>? _entries;

  Map<String, String> get _map => _entries ??= _load();

  Map<String, String> _load() {
    final raw = _prefs.getString(key);
    if (raw == null) return {};
    try {
      return (jsonDecode(raw) as Map<String, dynamic>).cast<String, String>();
    } on Object {
      return {};
    }
  }

  /// Whether [trackId] was looked up before.
  bool has(String trackId) => _map.containsKey(trackId);

  /// The Spotify URI of [trackId]; null when unknown or not on Spotify.
  String? uri(String trackId) {
    final value = _map[trackId];
    return value == null || value.isEmpty ? null : value;
  }

  /// Saves the result of a lookup ([uri] null = not found).
  Future<void> put(String trackId, String? uri) async {
    final map = _map
      ..remove(trackId)
      ..[trackId] = uri ?? '';
    while (map.length > maxEntries) {
      map.remove(map.keys.first);
    }
    await _prefs.setString(key, jsonEncode(map));
  }

  /// Forgets every match.
  Future<void> clear() async {
    _entries = {};
    await _prefs.remove(key);
  }
}

/// Keeps the Spotify token valid: loads it once, renews it before it ends.
class SpotifySession {
  /// Creates the session.
  SpotifySession({
    required this.store,
    required this.client,
    required this.clientId,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// Where the token is kept.
  final SpotifyTokenStore store;

  /// Renews tokens.
  final SpotifyTokenClient client;

  /// The configured client id.
  final String Function() clientId;

  final DateTime Function() _clock;

  SpotifyToken? _token;
  bool _loaded = false;
  Future<SpotifyToken?>? _refreshing;

  Future<SpotifyToken?> _current() async {
    if (!_loaded) {
      _token = await store.read();
      _loaded = true;
    }
    return _token;
  }

  /// Whether a token is saved.
  Future<bool> get signedIn async => await _current() != null;

  /// A valid access token, renewed when it ends soon or when [force]d;
  /// null when signed out.
  Future<String?> accessToken({bool force = false}) async {
    final token = await _current();
    if (token == null) return null;
    if (!force && !token.expiredAt(_clock())) return token.access;
    final renewed = await (_refreshing ??= _renew(token)
        .whenComplete(() => _refreshing = null));
    return renewed?.access;
  }

  Future<SpotifyToken?> _renew(SpotifyToken token) async {
    try {
      final fresh = await client.refresh(clientId: clientId(), token: token);
      await signIn(fresh);
      return fresh;
    } on SpotifyLoginException {
      // The refresh token was revoked: sign out.
      await signOut();
      return null;
    } on DioException catch (e) {
      throw SpotifyException(SpotifyError.network, e.message);
    }
  }

  /// Saves a new [token].
  Future<void> signIn(SpotifyToken token) async {
    _token = token;
    _loaded = true;
    await store.write(token);
  }

  /// Forgets the token.
  Future<void> signOut() async {
    _token = null;
    _loaded = true;
    await store.write(null);
  }
}

/// Where the Spotify token is kept.
@Riverpod(keepAlive: true)
SpotifyTokenStore spotifyTokenStore(Ref ref) => const SecureSpotifyTokenStore();

/// Talks to Spotify's token endpoint.
@Riverpod(keepAlive: true)
SpotifyTokenClient spotifyTokenClient(Ref ref) => SpotifyTokenClient();

/// The signed-in Spotify session.
@Riverpod(keepAlive: true)
SpotifySession spotifySession(Ref ref) => SpotifySession(
  store: ref.watch(spotifyTokenStoreProvider),
  client: ref.watch(spotifyTokenClientProvider),
  clientId: () => ref.read(spotifySettingsControllerProvider).clientId,
);

/// The Spotify Web API.
@Riverpod(keepAlive: true)
SpotifyApi spotifyApi(Ref ref) {
  final session = ref.watch(spotifySessionProvider);
  return HttpSpotifyApi(token: session.accessToken);
}

/// Song matches between Melody and Spotify.
@Riverpod(keepAlive: true)
SpotifyMatchCache spotifyMatchCache(Ref ref) =>
    SpotifyMatchCache(ref.watch(preferencesProvider));
