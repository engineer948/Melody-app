import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:meta/meta.dart';

/// Access and refresh token of a Spotify account.
@immutable
class SpotifyToken {
  /// Creates a token.
  const SpotifyToken({
    required this.access,
    required this.refresh,
    required this.expiresAt,
  });

  /// Restores a token saved with [toJson].
  factory SpotifyToken.fromJson(Map<String, dynamic> json) => SpotifyToken(
    access: json['access'] as String,
    refresh: json['refresh'] as String,
    expiresAt: DateTime.fromMillisecondsSinceEpoch(json['expiresAt'] as int),
  );

  /// Reads the token endpoint's answer; keeps [previousRefresh] when
  /// Spotify sends no new refresh token.
  factory SpotifyToken.fromResponse(
    Map<String, dynamic> json, {
    required DateTime now,
    String? previousRefresh,
  }) => SpotifyToken(
    access: json['access_token'] as String,
    refresh: json['refresh_token'] as String? ?? previousRefresh ?? '',
    expiresAt: now.add(Duration(seconds: json['expires_in'] as int? ?? 3600)),
  );

  /// Bearer token.
  final String access;

  /// Token to get a new [access] token.
  final String refresh;

  /// When [access] stops working.
  final DateTime expiresAt;

  /// Whether [access] should be renewed (a minute before it ends).
  bool expiredAt(DateTime now) =>
      !now.isBefore(expiresAt.subtract(const Duration(minutes: 1)));

  /// Serialises the token.
  Map<String, dynamic> toJson() => {
    'access': access,
    'refresh': refresh,
    'expiresAt': expiresAt.millisecondsSinceEpoch,
  };
}

/// Keeps the Spotify token out of plain storage (not in backups).
abstract interface class SpotifyTokenStore {
  /// The saved token.
  Future<SpotifyToken?> read();

  /// Saves [token]; null forgets it.
  Future<void> write(SpotifyToken? token);
}

/// [SpotifyTokenStore] in the platform keystore.
class SecureSpotifyTokenStore implements SpotifyTokenStore {
  /// Creates the store.
  const SecureSpotifyTokenStore([this._storage = const FlutterSecureStorage()]);

  final FlutterSecureStorage _storage;

  static const _key = 'spotify.token';

  @override
  Future<SpotifyToken?> read() async {
    final raw = await _storage.read(key: _key);
    if (raw == null) return null;
    try {
      return SpotifyToken.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      return null;
    }
  }

  @override
  Future<void> write(SpotifyToken? token) => token == null
      ? _storage.delete(key: _key)
      : _storage.write(key: _key, value: jsonEncode(token));
}

/// [SpotifyTokenStore] in memory; for tests.
class MemorySpotifyTokenStore implements SpotifyTokenStore {
  /// Creates the store.
  MemorySpotifyTokenStore([this.token]);

  /// The saved token.
  SpotifyToken? token;

  @override
  Future<SpotifyToken?> read() async => token;

  @override
  Future<void> write(SpotifyToken? token) async => this.token = token;
}

/// Spotify sign-in with the Authorization Code flow and PKCE.
///
/// Every user registers their own app on the Spotify developer dashboard
/// (development mode allows only five users per app) with [redirectUri],
/// and enters its client id. No client secret is involved.
abstract final class SpotifyAuth {
  /// Port of the local page Spotify sends the browser back to.
  static const port = 43987;

  /// Redirect URI to register in the Spotify app.
  static const redirectUri = 'http://127.0.0.1:$port/callback';

  /// Permissions asked for.
  static const scopes = [
    'user-read-playback-state',
    'user-modify-playback-state',
    'user-read-private',
  ];

  /// Spotify developer dashboard.
  static final Uri dashboard = Uri.parse(
    'https://developer.spotify.com/dashboard',
  );

  static const _chars =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';

  /// A random PKCE code verifier (64 characters).
  static String newVerifier([Random? random]) {
    final r = random ?? Random.secure();
    return List.generate(64, (_) => _chars[r.nextInt(_chars.length)]).join();
  }

  /// The S256 challenge of [verifier].
  static String challenge(String verifier) => base64Url
      .encode(sha256.convert(ascii.encode(verifier)).bytes)
      .replaceAll('=', '');

  /// The page where the user allows access.
  static Uri authorizeUrl({
    required String clientId,
    required String verifier,
    required String state,
  }) => Uri.https('accounts.spotify.com', '/authorize', {
    'client_id': clientId,
    'response_type': 'code',
    'redirect_uri': redirectUri,
    'code_challenge_method': 'S256',
    'code_challenge': challenge(verifier),
    'scope': scopes.join(' '),
    'state': state,
  });
}

/// Why a sign-in did not work.
enum SpotifyLoginError {
  /// The user refused or closed the page.
  denied,

  /// The local callback port is taken.
  portBusy,

  /// No answer within the time limit.
  timeout,

  /// Spotify refused the code or client id.
  rejected,
}

/// A failed sign-in.
class SpotifyLoginException implements Exception {
  /// Creates the exception.
  const SpotifyLoginException(this.error, [this.detail]);

  /// What went wrong.
  final SpotifyLoginError error;

  /// Spotify's message, if any.
  final String? detail;

  @override
  String toString() => 'SpotifyLoginException(${error.name}, $detail)';
}

/// Talks to Spotify's token endpoint.
class SpotifyTokenClient {
  /// Creates the client.
  SpotifyTokenClient({Dio? dio, DateTime Function()? clock})
    : _dio = dio ?? Dio(),
      _clock = clock ?? DateTime.now;

  final Dio _dio;
  final DateTime Function() _clock;

  static const _url = 'https://accounts.spotify.com/api/token';

  Future<Map<String, dynamic>> _post(Map<String, String> body) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        _url,
        data: body,
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
      return response.data ?? const {};
    } on DioException catch (e) {
      if (e.response == null) rethrow;
      final data = e.response?.data;
      throw SpotifyLoginException(
        SpotifyLoginError.rejected,
        data is Map ? '${data['error_description'] ?? data['error']}' : null,
      );
    }
  }

  /// Exchanges the authorization [code] for a token.
  Future<SpotifyToken> exchange({
    required String clientId,
    required String code,
    required String verifier,
  }) async => SpotifyToken.fromResponse(
    await _post({
      'grant_type': 'authorization_code',
      'code': code,
      'redirect_uri': SpotifyAuth.redirectUri,
      'client_id': clientId,
      'code_verifier': verifier,
    }),
    now: _clock(),
  );

  /// Gets a new access token with [token]'s refresh token.
  Future<SpotifyToken> refresh({
    required String clientId,
    required SpotifyToken token,
  }) async => SpotifyToken.fromResponse(
    await _post({
      'grant_type': 'refresh_token',
      'refresh_token': token.refresh,
      'client_id': clientId,
    }),
    now: _clock(),
    previousRefresh: token.refresh,
  );
}

/// Receives the browser's redirect on [SpotifyAuth.redirectUri].
class SpotifyCallbackServer {
  SpotifyCallbackServer._(this._server);

  final HttpServer _server;

  /// Starts listening on the loopback port.
  static Future<SpotifyCallbackServer> start() async {
    try {
      return SpotifyCallbackServer._(
        await HttpServer.bind(InternetAddress.loopbackIPv4, SpotifyAuth.port),
      );
    } on SocketException {
      throw const SpotifyLoginException(SpotifyLoginError.portBusy);
    }
  }

  /// Waits for the redirect and returns its code; [page] is shown in the
  /// browser afterwards.
  Future<String> code({
    required String state,
    required String page,
    Duration timeout = const Duration(minutes: 5),
  }) async {
    try {
      await for (final request in _server.timeout(timeout)) {
        if (request.uri.path != '/callback') {
          request.response.statusCode = HttpStatus.notFound;
          await request.response.close();
          continue;
        }
        final query = request.uri.queryParameters;
        request.response
          ..headers.contentType = ContentType.html
          ..write(page);
        await request.response.close();
        if (query['state'] != state) {
          throw const SpotifyLoginException(SpotifyLoginError.rejected);
        }
        final code = query['code'];
        if (code == null) {
          throw SpotifyLoginException(SpotifyLoginError.denied, query['error']);
        }
        return code;
      }
    } on TimeoutException {
      throw const SpotifyLoginException(SpotifyLoginError.timeout);
    } finally {
      await close();
    }
    throw const SpotifyLoginException(SpotifyLoginError.denied);
  }

  /// Stops listening.
  Future<void> close() => _server.close(force: true);
}
