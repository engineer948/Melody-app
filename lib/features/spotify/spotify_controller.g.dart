// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'spotify_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Opens Spotify's sign-in page in the browser.

@ProviderFor(spotifyUrlOpener)
final spotifyUrlOpenerProvider = SpotifyUrlOpenerProvider._();

/// Opens Spotify's sign-in page in the browser.

final class SpotifyUrlOpenerProvider
    extends $FunctionalProvider<UrlOpener, UrlOpener, UrlOpener>
    with $Provider<UrlOpener> {
  /// Opens Spotify's sign-in page in the browser.
  SpotifyUrlOpenerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'spotifyUrlOpenerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$spotifyUrlOpenerHash();

  @$internal
  @override
  $ProviderElement<UrlOpener> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  UrlOpener create(Ref ref) {
    return spotifyUrlOpener(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UrlOpener value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UrlOpener>(value),
    );
  }
}

String _$spotifyUrlOpenerHash() => r'2e2a04a38a00f77638490457e99592547e2378f3';

/// Starts the local page that receives Spotify's redirect.

@ProviderFor(spotifyCallbackServer)
final spotifyCallbackServerProvider = SpotifyCallbackServerProvider._();

/// Starts the local page that receives Spotify's redirect.

final class SpotifyCallbackServerProvider
    extends
        $FunctionalProvider<
          Future<SpotifyCallbackServer> Function(),
          Future<SpotifyCallbackServer> Function(),
          Future<SpotifyCallbackServer> Function()
        >
    with $Provider<Future<SpotifyCallbackServer> Function()> {
  /// Starts the local page that receives Spotify's redirect.
  SpotifyCallbackServerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'spotifyCallbackServerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$spotifyCallbackServerHash();

  @$internal
  @override
  $ProviderElement<Future<SpotifyCallbackServer> Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Future<SpotifyCallbackServer> Function() create(Ref ref) {
    return spotifyCallbackServer(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Future<SpotifyCallbackServer> Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride:
          $SyncValueProvider<Future<SpotifyCallbackServer> Function()>(value),
    );
  }
}

String _$spotifyCallbackServerHash() =>
    r'cb02ca9d80695f688f638d9c20c8900b29677f60';

/// The connected Spotify account; null when not connected.

@ProviderFor(SpotifyAccount)
final spotifyAccountProvider = SpotifyAccountProvider._();

/// The connected Spotify account; null when not connected.
final class SpotifyAccountProvider
    extends $AsyncNotifierProvider<SpotifyAccount, SpotifyProfile?> {
  /// The connected Spotify account; null when not connected.
  SpotifyAccountProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'spotifyAccountProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$spotifyAccountHash();

  @$internal
  @override
  SpotifyAccount create() => SpotifyAccount();
}

String _$spotifyAccountHash() => r'dac680263375b7b78e7f206974f1536571e8af4e';

/// The connected Spotify account; null when not connected.

abstract class _$SpotifyAccount extends $AsyncNotifier<SpotifyProfile?> {
  FutureOr<SpotifyProfile?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<SpotifyProfile?>, SpotifyProfile?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<SpotifyProfile?>, SpotifyProfile?>,
              AsyncValue<SpotifyProfile?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Devices with Spotify open, for the device picker.

@ProviderFor(spotifyDevices)
final spotifyDevicesProvider = SpotifyDevicesProvider._();

/// Devices with Spotify open, for the device picker.

final class SpotifyDevicesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<SpotifyDevice>>,
          List<SpotifyDevice>,
          FutureOr<List<SpotifyDevice>>
        >
    with
        $FutureModifier<List<SpotifyDevice>>,
        $FutureProvider<List<SpotifyDevice>> {
  /// Devices with Spotify open, for the device picker.
  SpotifyDevicesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'spotifyDevicesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$spotifyDevicesHash();

  @$internal
  @override
  $FutureProviderElement<List<SpotifyDevice>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<SpotifyDevice>> create(Ref ref) {
    return spotifyDevices(ref);
  }
}

String _$spotifyDevicesHash() => r'b0fb018793f6586eade487eddfc96dc9c55f2d56';
