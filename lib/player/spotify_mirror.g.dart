// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'spotify_mirror.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Latest [SpotifyMirrorStatus].

@ProviderFor(SpotifyMirrorState)
final spotifyMirrorStateProvider = SpotifyMirrorStateProvider._();

/// Latest [SpotifyMirrorStatus].
final class SpotifyMirrorStateProvider
    extends $NotifierProvider<SpotifyMirrorState, SpotifyMirrorStatus> {
  /// Latest [SpotifyMirrorStatus].
  SpotifyMirrorStateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'spotifyMirrorStateProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$spotifyMirrorStateHash();

  @$internal
  @override
  SpotifyMirrorState create() => SpotifyMirrorState();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SpotifyMirrorStatus value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SpotifyMirrorStatus>(value),
    );
  }
}

String _$spotifyMirrorStateHash() =>
    r'2159200aca30e5999bf85ce0d1d8b279f4b363b1';

/// Latest [SpotifyMirrorStatus].

abstract class _$SpotifyMirrorState extends $Notifier<SpotifyMirrorStatus> {
  SpotifyMirrorStatus build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SpotifyMirrorStatus, SpotifyMirrorStatus>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SpotifyMirrorStatus, SpotifyMirrorStatus>,
              SpotifyMirrorStatus,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Mirrors playback to Spotify while it is switched on in the settings.

@ProviderFor(spotifyMirror)
final spotifyMirrorProvider = SpotifyMirrorProvider._();

/// Mirrors playback to Spotify while it is switched on in the settings.

final class SpotifyMirrorProvider
    extends $FunctionalProvider<SpotifyMirror, SpotifyMirror, SpotifyMirror>
    with $Provider<SpotifyMirror> {
  /// Mirrors playback to Spotify while it is switched on in the settings.
  SpotifyMirrorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'spotifyMirrorProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$spotifyMirrorHash();

  @$internal
  @override
  $ProviderElement<SpotifyMirror> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SpotifyMirror create(Ref ref) {
    return spotifyMirror(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SpotifyMirror value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SpotifyMirror>(value),
    );
  }
}

String _$spotifyMirrorHash() => r'600c4c3730a366776b643a2709cca5ac9b349c14';
