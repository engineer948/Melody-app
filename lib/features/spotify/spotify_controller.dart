import 'dart:convert';

import 'package:melody/data/spotify/spotify_api.dart';
import 'package:melody/data/spotify/spotify_auth.dart';
import 'package:melody/data/spotify/spotify_settings.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:url_launcher/url_launcher.dart';

part 'spotify_controller.g.dart';

/// Opens a web page outside the app; returns whether it worked.
typedef UrlOpener = Future<bool> Function(Uri url);

/// Opens Spotify's sign-in page in the browser.
@Riverpod(keepAlive: true)
UrlOpener spotifyUrlOpener(Ref ref) =>
    (url) => launchUrl(url, mode: LaunchMode.externalApplication);

/// Starts the local page that receives Spotify's redirect.
@Riverpod(keepAlive: true)
Future<SpotifyCallbackServer> Function() spotifyCallbackServer(Ref ref) =>
    SpotifyCallbackServer.start;

/// The connected Spotify account; null when not connected.
@Riverpod(keepAlive: true)
class SpotifyAccount extends _$SpotifyAccount {
  @override
  Future<SpotifyProfile?> build() async {
    if (!await ref.watch(spotifySessionProvider).signedIn) return null;
    try {
      return await ref.watch(spotifyApiProvider).me();
    } on SpotifyException catch (e) {
      if (e.error == SpotifyError.signedOut) return null;
      rethrow;
    }
  }

  /// Signs in with the user's own [clientId]; [donePage] is the text
  /// shown in the browser afterwards.
  ///
  /// Throws [SpotifyLoginException] when it does not work.
  Future<void> connect(String clientId, {required String donePage}) async {
    final id = clientId.trim();
    await ref
        .read(spotifySettingsControllerProvider.notifier)
        .update((s) => s.copyWith(clientId: id));
    final verifier = SpotifyAuth.newVerifier();
    final state = SpotifyAuth.newVerifier().substring(0, 24);
    final server = await ref.read(spotifyCallbackServerProvider)();
    final opened = await ref.read(spotifyUrlOpenerProvider)(
      SpotifyAuth.authorizeUrl(clientId: id, verifier: verifier, state: state),
    );
    if (!opened) {
      await server.close();
      throw const SpotifyLoginException(SpotifyLoginError.denied);
    }
    final code = await server.code(state: state, page: _page(donePage));
    final token = await ref
        .read(spotifyTokenClientProvider)
        .exchange(clientId: id, code: code, verifier: verifier);
    await ref.read(spotifySessionProvider).signIn(token);
    ref.invalidateSelf();
    await future;
  }

  /// Signs out and stops mirroring.
  Future<void> disconnect() async {
    await ref
        .read(spotifySettingsControllerProvider.notifier)
        .update((s) => s.copyWith(enabled: false));
    await ref.read(spotifySessionProvider).signOut();
    ref.invalidateSelf();
  }

  static String _page(String text) {
    final body = const HtmlEscape().convert(text);
    return [
      '<!DOCTYPE html><html><head><meta charset="utf-8">',
      '<meta name="viewport" content="width=device-width,initial-scale=1">',
      '<title>Melody</title></head>',
      '<body style="font-family:sans-serif;padding:2em;text-align:center">',
      '<h1>&#9835;</h1><p>$body</p></body></html>',
    ].join();
  }
}

/// Devices with Spotify open, for the device picker.
@riverpod
Future<List<SpotifyDevice>> spotifyDevices(Ref ref) =>
    ref.watch(spotifyApiProvider).devices();
