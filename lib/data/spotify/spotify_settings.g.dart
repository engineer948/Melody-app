// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'spotify_settings.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Holds and persists [SpotifySettings].

@ProviderFor(SpotifySettingsController)
final spotifySettingsControllerProvider = SpotifySettingsControllerProvider._();

/// Holds and persists [SpotifySettings].
final class SpotifySettingsControllerProvider
    extends $NotifierProvider<SpotifySettingsController, SpotifySettings> {
  /// Holds and persists [SpotifySettings].
  SpotifySettingsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'spotifySettingsControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$spotifySettingsControllerHash();

  @$internal
  @override
  SpotifySettingsController create() => SpotifySettingsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SpotifySettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SpotifySettings>(value),
    );
  }
}

String _$spotifySettingsControllerHash() =>
    r'c557242c0ff4306ebe089864352cdbe3cc12f38f';

/// Holds and persists [SpotifySettings].

abstract class _$SpotifySettingsController extends $Notifier<SpotifySettings> {
  SpotifySettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SpotifySettings, SpotifySettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SpotifySettings, SpotifySettings>,
              SpotifySettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Where the Spotify token is kept.

@ProviderFor(spotifyTokenStore)
final spotifyTokenStoreProvider = SpotifyTokenStoreProvider._();

/// Where the Spotify token is kept.

final class SpotifyTokenStoreProvider
    extends
        $FunctionalProvider<
          SpotifyTokenStore,
          SpotifyTokenStore,
          SpotifyTokenStore
        >
    with $Provider<SpotifyTokenStore> {
  /// Where the Spotify token is kept.
  SpotifyTokenStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'spotifyTokenStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$spotifyTokenStoreHash();

  @$internal
  @override
  $ProviderElement<SpotifyTokenStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SpotifyTokenStore create(Ref ref) {
    return spotifyTokenStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SpotifyTokenStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SpotifyTokenStore>(value),
    );
  }
}

String _$spotifyTokenStoreHash() => r'089442d6ab7bcf000765e75ecf3b306ffd1942b6';

/// Talks to Spotify's token endpoint.

@ProviderFor(spotifyTokenClient)
final spotifyTokenClientProvider = SpotifyTokenClientProvider._();

/// Talks to Spotify's token endpoint.

final class SpotifyTokenClientProvider
    extends
        $FunctionalProvider<
          SpotifyTokenClient,
          SpotifyTokenClient,
          SpotifyTokenClient
        >
    with $Provider<SpotifyTokenClient> {
  /// Talks to Spotify's token endpoint.
  SpotifyTokenClientProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'spotifyTokenClientProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$spotifyTokenClientHash();

  @$internal
  @override
  $ProviderElement<SpotifyTokenClient> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SpotifyTokenClient create(Ref ref) {
    return spotifyTokenClient(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SpotifyTokenClient value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SpotifyTokenClient>(value),
    );
  }
}

String _$spotifyTokenClientHash() =>
    r'e67ef4fa05426507cc922906e2222196ef51b33c';

/// The signed-in Spotify session.

@ProviderFor(spotifySession)
final spotifySessionProvider = SpotifySessionProvider._();

/// The signed-in Spotify session.

final class SpotifySessionProvider
    extends $FunctionalProvider<SpotifySession, SpotifySession, SpotifySession>
    with $Provider<SpotifySession> {
  /// The signed-in Spotify session.
  SpotifySessionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'spotifySessionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$spotifySessionHash();

  @$internal
  @override
  $ProviderElement<SpotifySession> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SpotifySession create(Ref ref) {
    return spotifySession(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SpotifySession value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SpotifySession>(value),
    );
  }
}

String _$spotifySessionHash() => r'cb5fb67de6d2f220773aff4f70323285f1ff1074';

/// The Spotify Web API.

@ProviderFor(spotifyApi)
final spotifyApiProvider = SpotifyApiProvider._();

/// The Spotify Web API.

final class SpotifyApiProvider
    extends $FunctionalProvider<SpotifyApi, SpotifyApi, SpotifyApi>
    with $Provider<SpotifyApi> {
  /// The Spotify Web API.
  SpotifyApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'spotifyApiProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$spotifyApiHash();

  @$internal
  @override
  $ProviderElement<SpotifyApi> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SpotifyApi create(Ref ref) {
    return spotifyApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SpotifyApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SpotifyApi>(value),
    );
  }
}

String _$spotifyApiHash() => r'8e2f8f0b5b8d8c08e42cc2b729647014306098fd';

/// Song matches between Melody and Spotify.

@ProviderFor(spotifyMatchCache)
final spotifyMatchCacheProvider = SpotifyMatchCacheProvider._();

/// Song matches between Melody and Spotify.

final class SpotifyMatchCacheProvider
    extends
        $FunctionalProvider<
          SpotifyMatchCache,
          SpotifyMatchCache,
          SpotifyMatchCache
        >
    with $Provider<SpotifyMatchCache> {
  /// Song matches between Melody and Spotify.
  SpotifyMatchCacheProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'spotifyMatchCacheProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$spotifyMatchCacheHash();

  @$internal
  @override
  $ProviderElement<SpotifyMatchCache> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SpotifyMatchCache create(Ref ref) {
    return spotifyMatchCache(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SpotifyMatchCache value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SpotifyMatchCache>(value),
    );
  }
}

String _$spotifyMatchCacheHash() => r'd020f80e5a75906d01795ddcd4cb30679b69eb80';
