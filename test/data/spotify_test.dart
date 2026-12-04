import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melody/data/spotify/spotify_api.dart';
import 'package:melody/data/spotify/spotify_auth.dart';
import 'package:melody/data/spotify/spotify_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TokenClient extends SpotifyTokenClient {
  _TokenClient({this.fail = false});

  final bool fail;
  int refreshes = 0;

  @override
  Future<SpotifyToken> refresh({
    required String clientId,
    required SpotifyToken token,
  }) async {
    refreshes++;
    if (fail) throw const SpotifyLoginException(SpotifyLoginError.rejected);
    return SpotifyToken(
      access: 'new',
      refresh: token.refresh,
      expiresAt: DateTime(2026, 12, 4, 13),
    );
  }
}

DioException _error(int status, Object? data) => DioException(
  requestOptions: RequestOptions(),
  response: Response(
    requestOptions: RequestOptions(),
    statusCode: status,
    data: data,
  ),
);

void main() {
  test('PKCE challenge follows RFC 7636', () {
    expect(
      SpotifyAuth.challenge('dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk'),
      'E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM',
    );
    expect(SpotifyAuth.newVerifier(), hasLength(64));
  });

  test('the authorize URL carries client id, redirect, challenge, scopes', () {
    final url = SpotifyAuth.authorizeUrl(
      clientId: 'abc',
      verifier: 'v' * 64,
      state: 's1',
    );
    expect(url.host, 'accounts.spotify.com');
    expect(url.queryParameters['client_id'], 'abc');
    expect(url.queryParameters['redirect_uri'], SpotifyAuth.redirectUri);
    expect(url.queryParameters['code_challenge_method'], 'S256');
    expect(
      url.queryParameters['scope'],
      contains('user-modify-playback-state'),
    );
    expect(url.queryParameters['state'], 's1');
  });

  test('token answer keeps the old refresh token when none is sent', () {
    final token = SpotifyToken.fromResponse(
      const {'access_token': 'a', 'expires_in': 3600},
      now: DateTime(2026),
      previousRefresh: 'r',
    );
    expect(token.refresh, 'r');
    expect(token.expiresAt, DateTime(2026, 1, 1, 1));
    expect(SpotifyToken.fromJson(token.toJson()).access, 'a');
  });

  group('session', () {
    final expired = SpotifyToken(
      access: 'old',
      refresh: 'r',
      expiresAt: DateTime(2026, 12, 4, 11),
    );

    test('renews an ended token once and saves it', () async {
      final store = MemorySpotifyTokenStore(expired);
      final client = _TokenClient();
      final session = SpotifySession(
        store: store,
        client: client,
        clientId: () => 'abc',
        clock: () => DateTime(2026, 12, 4, 12),
      );
      final tokens = await Future.wait([
        session.accessToken(),
        session.accessToken(),
      ]);
      expect(tokens, ['new', 'new']);
      expect(client.refreshes, 1);
      expect(store.token?.access, 'new');
    });

    test('a revoked refresh token signs out', () async {
      final store = MemorySpotifyTokenStore(expired);
      final session = SpotifySession(
        store: store,
        client: _TokenClient(fail: true),
        clientId: () => 'abc',
        clock: () => DateTime(2026, 12, 4, 12),
      );
      expect(await session.accessToken(), isNull);
      expect(store.token, isNull);
      expect(await session.signedIn, isFalse);
    });
  });

  test('errors are mapped to what the UI explains', () {
    SpotifyError map(int status, [Object? data]) =>
        HttpSpotifyApi.mapError(_error(status, data)).error;
    expect(
      map(403, {
        'error': {'status': 403, 'message': 'x', 'reason': 'PREMIUM_REQUIRED'},
      }),
      SpotifyError.premiumRequired,
    );
    expect(
      map(403, {
        'error': {'reason': 'VOLUME_CONTROL_DISALLOW'},
      }),
      SpotifyError.volumeUnsupported,
    );
    expect(map(404), SpotifyError.noDevice);
    expect(map(429), SpotifyError.rateLimited);
    expect(map(401), SpotifyError.signedOut);
    expect(
      HttpSpotifyApi.mapError(DioException(requestOptions: RequestOptions()))
          .error,
      SpotifyError.network,
    );
  });

  test('the callback server returns the code and shows the page', () async {
    final server = await SpotifyCallbackServer.start();
    final code = server.code(state: 'st', page: 'done');
    final client = HttpClient();
    final request = await client.getUrl(
      Uri.parse('${SpotifyAuth.redirectUri}?code=c0de&state=st'),
    );
    final response = await request.close();
    expect(response.statusCode, 200);
    expect(await code, 'c0de');
    client.close();
  });

  test('a wrong state is refused', () async {
    final server = await SpotifyCallbackServer.start();
    final code = server.code(state: 'st', page: 'done');
    final client = HttpClient();
    await (await client.getUrl(
      Uri.parse('${SpotifyAuth.redirectUri}?code=x&state=evil'),
    )).close();
    await expectLater(code, throwsA(isA<SpotifyLoginException>()));
    client.close();
  });

  test('match cache remembers hits and misses', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final cache = SpotifyMatchCache(prefs);
    await cache.put('a', 'spotify:track:1');
    await cache.put('b', null);
    final again = SpotifyMatchCache(prefs);
    expect(again.uri('a'), 'spotify:track:1');
    expect(again.has('b'), isTrue);
    expect(again.uri('b'), isNull);
    expect(again.has('c'), isFalse);
  });

  test('settings survive a round trip', () {
    const settings = SpotifySettings(
      enabled: true,
      clientId: 'abc',
      deviceId: 'd1',
      deviceName: 'PC',
      mute: false,
    );
    final back = SpotifySettings.fromJson(settings.toJson());
    expect(back.enabled, isTrue);
    expect(back.deviceName, 'PC');
    expect(back.mute, isFalse);
    expect(back.copyWith(clearDevice: true).deviceId, isNull);
  });
}
