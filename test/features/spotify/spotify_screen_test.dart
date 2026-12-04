import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melody/core/router/app_router.dart';
import 'package:melody/core/settings/locale_controller.dart';
import 'package:melody/data/spotify/spotify_api.dart';
import 'package:melody/data/spotify/spotify_auth.dart';
import 'package:melody/data/spotify/spotify_settings.dart';
import 'package:melody/features/spotify/spotify_controller.dart';

import '../../helpers/fake_spotify.dart';
import '../../helpers/pump_app.dart';

final _token = SpotifyToken(
  access: 'a',
  refresh: 'r',
  expiresAt: DateTime(2100),
);

class _TokenClient extends SpotifyTokenClient {
  String? code;
  String? verifier;

  @override
  Future<SpotifyToken> exchange({
    required String clientId,
    required String code,
    required String verifier,
  }) async {
    this.code = code;
    this.verifier = verifier;
    return _token;
  }
}

class _RealHttp extends HttpOverrides {
  _RealHttp();
}

Future<ProviderContainer> _open(
  WidgetTester tester, {
  required FakeSpotifyApi api,
  SpotifyToken? token,
}) async {
  final container = await pumpApp(
    tester,
    preferences: const {LocaleController.localeKey: 'en'},
    size: const Size(400, 2000),
    overrides: [
      spotifyApiProvider.overrideWithValue(api),
      spotifyTokenStoreProvider.overrideWithValue(
        MemorySpotifyTokenStore(token),
      ),
    ],
  );
  container.read(appRouterProvider).go('/home/settings/spotify');
  await tester.pumpAndSettle();
  return container;
}

void main() {
  testWidgets('settings lead to the Spotify screen', (tester) async {
    await pumpApp(
      tester,
      preferences: const {LocaleController.localeKey: 'en'},
      size: const Size(400, 12000),
      overrides: [
        spotifyTokenStoreProvider.overrideWithValue(MemorySpotifyTokenStore()),
      ],
    );
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play along on Spotify'));
    await tester.pumpAndSettle();
    expect(find.text('Connect to Spotify'), findsOneWidget);
    expect(find.text(SpotifyAuth.redirectUri), findsOneWidget);
  });

  testWidgets('without a Client ID, connecting asks for it', (tester) async {
    await _open(tester, api: FakeSpotifyApi());
    await tester.tap(find.text('Connect to Spotify'));
    await tester.pump();
    expect(find.text('Paste the Client ID first.'), findsOneWidget);
  });

  testWidgets('connected: account, switch and device picker', (tester) async {
    final api = FakeSpotifyApi(
      deviceList: const [
        SpotifyDevice(id: 'pc', name: 'Desk PC', type: 'Computer'),
      ],
    );
    final container = await _open(tester, api: api, token: _token);
    expect(find.text('Aylin'), findsOneWidget);
    expect(find.text('Premium'), findsOneWidget);

    await tester.tap(find.text('Desk PC'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play along on Spotify'));
    await tester.pumpAndSettle();
    final settings = container.read(spotifySettingsControllerProvider);
    expect(settings.enabled, isTrue);
    expect(settings.deviceId, 'pc');
    expect(settings.deviceName, 'Desk PC');

    await tester.tap(find.text('Disconnect'));
    await tester.pumpAndSettle();
    expect(find.text('Connect to Spotify'), findsOneWidget);
    expect(container.read(spotifySettingsControllerProvider).enabled, isFalse);
  });

  testWidgets('a free account is told that Premium is needed', (tester) async {
    await _open(
      tester,
      api: FakeSpotifyApi(
        profile: const SpotifyProfile(name: 'Aylin', product: 'free'),
      ),
      token: _token,
    );
    expect(find.textContaining('not Premium'), findsOneWidget);
  });

  // The widget test binding fakes HttpClient; this test needs a real one.
  test('connecting signs in through the browser redirect', () {
    return HttpOverrides.runWithHttpOverrides(_connect, _RealHttp());
  });
}

Future<void> _connect() async {
  final tokens = _TokenClient();
  final store = MemorySpotifyTokenStore();
  final client = HttpClient();
  addTearDown(client.close);
  final container = await createContainer(
    overrides: [
      spotifyApiProvider.overrideWithValue(FakeSpotifyApi()),
      spotifyTokenStoreProvider.overrideWithValue(store),
      spotifyTokenClientProvider.overrideWithValue(tokens),
      // The "browser" follows Spotify's redirect straight away.
      spotifyUrlOpenerProvider.overrideWithValue((url) async {
        final state = url.queryParameters['state'];
        // Like a browser: the app does not wait for the page.
        unawaited(
          client
              .getUrl(
                Uri.parse('${SpotifyAuth.redirectUri}?code=c0de&state=$state'),
              )
              .then((request) => request.close()),
        );
        return true;
      }),
    ],
  );
  await container
      .read(spotifyAccountProvider.notifier)
      .connect(' my-client ', donePage: 'Done');
  expect(tokens.code, 'c0de');
  expect(tokens.verifier, hasLength(64));
  expect(store.token?.access, 'a');
  expect(
    container.read(spotifySettingsControllerProvider).clientId,
    'my-client',
  );
  expect((await container.read(spotifyAccountProvider.future))?.name, 'Aylin');
}
