import 'package:dio/dio.dart';
import 'package:melody/domain/spotify/spotify_match.dart';
import 'package:meta/meta.dart';

/// Kinds of Spotify errors the UI explains.
enum SpotifyError {
  /// Not signed in, or the sign-in was revoked.
  signedOut,

  /// Playback control needs Spotify Premium.
  premiumRequired,

  /// The chosen device is not open / not found.
  noDevice,

  /// The device does not let its volume be changed.
  volumeUnsupported,

  /// Too many requests; Spotify asked to wait.
  rateLimited,

  /// No connection.
  network,

  /// Anything else.
  other,
}

/// A failed Spotify request.
class SpotifyException implements Exception {
  /// Creates the exception.
  const SpotifyException(this.error, [this.detail]);

  /// What went wrong.
  final SpotifyError error;

  /// Spotify's message, if any.
  final String? detail;

  @override
  String toString() => 'SpotifyException(${error.name}, $detail)';
}

/// A Spotify Connect device.
@immutable
class SpotifyDevice {
  /// Creates a device.
  const SpotifyDevice({
    required this.id,
    required this.name,
    required this.type,
    this.isActive = false,
    this.supportsVolume = true,
    this.volume,
  });

  /// Reads a device object.
  factory SpotifyDevice.fromJson(Map<String, dynamic> json) => SpotifyDevice(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    type: json['type'] as String? ?? '',
    isActive: json['is_active'] as bool? ?? false,
    supportsVolume: json['supports_volume'] as bool? ?? true,
    volume: json['volume_percent'] as int?,
  );

  /// Device id.
  final String id;

  /// Name shown in Spotify.
  final String name;

  /// Computer, Smartphone, Speaker...
  final String type;

  /// Whether it is the device playing right now.
  final bool isActive;

  /// Whether the volume can be set.
  final bool supportsVolume;

  /// Volume in percent.
  final int? volume;
}

/// The signed-in Spotify user.
@immutable
class SpotifyProfile {
  /// Creates a profile.
  const SpotifyProfile({required this.name, this.product});

  /// Reads `/v1/me`.
  factory SpotifyProfile.fromJson(Map<String, dynamic> json) => SpotifyProfile(
    name: json['display_name'] as String? ?? json['id'] as String? ?? 'Spotify',
    product: json['product'] as String?,
  );

  /// Display name.
  final String name;

  /// `premium`, `free`… (null when Spotify does not say).
  final String? product;

  /// Whether the account can be controlled (unknown counts as yes).
  bool get premium => product == null || product == 'premium';
}

/// The parts of the Spotify Web API that Melody uses.
abstract interface class SpotifyApi {
  /// The signed-in user.
  Future<SpotifyProfile> me();

  /// Devices with Spotify open.
  Future<List<SpotifyDevice>> devices();

  /// Tracks for [query] (at most [limit]).
  Future<List<SpotifyTrack>> search(String query, {int limit = 5});

  /// Plays [uri] from [position] on [deviceId].
  Future<void> play(String uri, Duration position, {String? deviceId});

  /// Pauses playback.
  Future<void> pause({String? deviceId});

  /// Moves to [position].
  Future<void> seek(Duration position, {String? deviceId});

  /// Sets the volume of [deviceId] in percent.
  Future<void> volume(int percent, {String? deviceId});
}

/// [SpotifyApi] over HTTP.
class HttpSpotifyApi implements SpotifyApi {
  /// Creates the client; [token] returns a valid access token (renewing
  /// it when needed) or null when signed out.
  HttpSpotifyApi({required this.token, Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: 'https://api.spotify.com/v1/',
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 15),
            ),
          );

  /// Current access token.
  final Future<String?> Function({bool force}) token;

  final Dio _dio;

  Future<Response<dynamic>> _call(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Object? body,
  }) async {
    for (var attempt = 0; ; attempt++) {
      final access = await token(force: attempt > 0);
      if (access == null) throw const SpotifyException(SpotifyError.signedOut);
      try {
        return await _dio.request<dynamic>(
          path,
          queryParameters: query,
          data: body,
          options: Options(
            method: method,
            headers: {'Authorization': 'Bearer $access'},
          ),
        );
      } on DioException catch (e) {
        final status = e.response?.statusCode;
        if (status == 401 && attempt == 0) continue;
        throw mapError(e);
      }
    }
  }

  /// Turns a failed request into a [SpotifyException].
  @visibleForTesting
  static SpotifyException mapError(DioException e) {
    final response = e.response;
    if (response == null) {
      return SpotifyException(SpotifyError.network, e.message);
    }
    final data = response.data;
    final error = data is Map ? data['error'] : null;
    final reason = error is Map ? '${error['reason'] ?? ''}' : '';
    final message = error is Map ? '${error['message'] ?? ''}' : '$error';
    final kind = switch (response.statusCode) {
      401 => SpotifyError.signedOut,
      429 => SpotifyError.rateLimited,
      403 when reason == 'PREMIUM_REQUIRED' => SpotifyError.premiumRequired,
      403 when reason == 'VOLUME_CONTROL_DISALLOW' =>
        SpotifyError.volumeUnsupported,
      403 when message.toLowerCase().contains('premium') =>
        SpotifyError.premiumRequired,
      404 => SpotifyError.noDevice,
      _ => SpotifyError.other,
    };
    return SpotifyException(kind, message.isEmpty ? reason : message);
  }

  Map<String, dynamic> _device(String? deviceId) => {
    if (deviceId != null && deviceId.isNotEmpty) 'device_id': deviceId,
  };

  @override
  Future<SpotifyProfile> me() async => SpotifyProfile.fromJson(
    (await _call('GET', 'me')).data as Map<String, dynamic>,
  );

  @override
  Future<List<SpotifyDevice>> devices() async {
    final data = (await _call('GET', 'me/player/devices')).data;
    return [
      for (final d in (data as Map)['devices'] as List<dynamic>? ?? const [])
        SpotifyDevice.fromJson(d as Map<String, dynamic>),
    ].where((d) => d.id.isNotEmpty).toList();
  }

  @override
  Future<List<SpotifyTrack>> search(String query, {int limit = 5}) async {
    final data = (await _call(
      'GET',
      'search',
      query: {'q': query, 'type': 'track', 'limit': limit},
    )).data;
    final tracks = (data as Map)['tracks'];
    return [
      for (final t in (tracks as Map?)?['items'] as List<dynamic>? ?? const [])
        if (t is Map<String, dynamic> && t['uri'] is String)
          SpotifyTrack.fromJson(t),
    ];
  }

  @override
  Future<void> play(String uri, Duration position, {String? deviceId}) => _call(
    'PUT',
    'me/player/play',
    query: _device(deviceId),
    body: {
      'uris': [uri],
      'position_ms': position.inMilliseconds,
    },
  );

  @override
  Future<void> pause({String? deviceId}) async {
    try {
      await _call('PUT', 'me/player/pause', query: _device(deviceId));
    } on SpotifyException catch (e) {
      // Already paused / nothing playing.
      if (e.error != SpotifyError.other && e.error != SpotifyError.noDevice) {
        rethrow;
      }
    }
  }

  @override
  Future<void> seek(Duration position, {String? deviceId}) => _call(
    'PUT',
    'me/player/seek',
    query: {'position_ms': position.inMilliseconds, ..._device(deviceId)},
  );

  @override
  Future<void> volume(int percent, {String? deviceId}) => _call(
    'PUT',
    'me/player/volume',
    query: {'volume_percent': percent, ..._device(deviceId)},
  );
}
