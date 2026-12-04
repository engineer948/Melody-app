import 'package:melody/domain/models/media.dart';
import 'package:meta/meta.dart';

/// One track of a Spotify search result.
@immutable
class SpotifyTrack {
  /// Creates a result.
  const SpotifyTrack({
    required this.uri,
    required this.name,
    required this.artists,
    this.duration,
  });

  /// Reads a track object of the Spotify Web API.
  factory SpotifyTrack.fromJson(Map<String, dynamic> json) => SpotifyTrack(
    uri: json['uri'] as String,
    name: json['name'] as String? ?? '',
    artists: [
      for (final a in json['artists'] as List<dynamic>? ?? const [])
        (a as Map<String, dynamic>)['name'] as String? ?? '',
    ],
    duration: switch (json['duration_ms']) {
      final int ms => Duration(milliseconds: ms),
      _ => null,
    },
  );

  /// `spotify:track:…`.
  final String uri;

  /// Title.
  final String name;

  /// Artist names.
  final List<String> artists;

  /// Length.
  final Duration? duration;
}

/// Finds the Spotify track that is the same song as a [Track].
abstract final class SpotifyMatcher {
  static final _brackets = RegExp(r'\s*[\(\[][^\)\]]*[\)\]]');
  static final _suffix = RegExp(
    r'\s+-\s+.*\b(remaster(ed)?|live|version|edit|mix|mono|stereo|demo)\b.*$',
  );
  static final _feat = RegExp(r'\s+(feat\.?|ft\.?|featuring)\s+.*$');
  static final _nonWord = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

  static const _folds = {
    'ı': 'i',
    'İ': 'i',
    'ş': 's',
    'ğ': 'g',
    'ü': 'u',
    'ö': 'o',
    'ç': 'c',
    'ə': 'e',
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ä': 'a',
    'ã': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'í': 'i',
    'î': 'i',
    'ï': 'i',
    'ó': 'o',
    'ô': 'o',
    'õ': 'o',
    'ú': 'u',
    'û': 'u',
    'ñ': 'n',
  };

  /// Lower case, without accents, brackets, "feat." or remaster notes.
  @visibleForTesting
  static String normalize(String text) {
    var s = text.toLowerCase();
    s = s.replaceAll(_brackets, '');
    s = s.replaceAll(_suffix, '');
    s = s.replaceAll(_feat, '');
    final out = StringBuffer();
    for (final rune in s.runes) {
      final c = String.fromCharCode(rune);
      out.write(_folds[c] ?? c);
    }
    return out.toString().replaceAll(_nonWord, ' ').trim();
  }

  /// Search query for [track], e.g. `track:Yesterday artist:The Beatles`.
  static String query(Track track) {
    final title = _clean(track.title);
    final artist = _mainArtist(track);
    return artist.isEmpty ? 'track:$title' : 'track:$title artist:$artist';
  }

  /// A looser query without field filters, for a second try.
  static String looseQuery(Track track) =>
      '${_clean(track.title)} ${_mainArtist(track)}'.trim();

  static String _clean(String text) =>
      text.replaceAll(_brackets, '').replaceAll('"', '').trim();

  static String _mainArtist(Track track) => _clean(
    track.artists.isNotEmpty
        ? track.artists.first.name
        : (track.albumArtist ?? ''),
  );

  /// The best of [candidates] for [track], or null if none is close.
  static SpotifyTrack? best(Track track, List<SpotifyTrack> candidates) {
    SpotifyTrack? best;
    var bestScore = 0;
    for (final candidate in candidates) {
      final s = score(track, candidate);
      if (s > bestScore) {
        best = candidate;
        bestScore = s;
      }
    }
    return bestScore >= minScore ? best : null;
  }

  /// Lowest [score] accepted as the same song.
  static const minScore = 5;

  /// How well [candidate] fits [track]: title 4 (or 2 if one contains
  /// the other), artist 2, length within 5 s 2 (within 15 s 1).
  @visibleForTesting
  static int score(Track track, SpotifyTrack candidate) {
    var points = 0;
    final a = normalize(track.title);
    final b = normalize(candidate.name);
    if (a.isEmpty || b.isEmpty) return 0;
    if (a == b) {
      points += 4;
    } else if (a.contains(b) || b.contains(a)) {
      points += 2;
    } else {
      return 0;
    }
    final ours = {
      for (final artist in track.artists) normalize(artist.name),
      if (track.albumArtist case final album?) normalize(album),
    }..remove('');
    final theirs = {for (final n in candidate.artists) normalize(n)};
    final artistMatch = ours.any(
      (o) => theirs.any((t) => t == o || t.contains(o) || o.contains(t)),
    );
    if (artistMatch) points += 2;
    if (ours.isEmpty) points += 1;
    final ourLength = track.duration;
    final theirLength = candidate.duration;
    if (ourLength != null && theirLength != null) {
      final diff = (ourLength - theirLength).abs();
      if (diff <= const Duration(seconds: 5)) {
        points += 2;
      } else if (diff <= const Duration(seconds: 15)) {
        points += 1;
      }
    }
    return points;
  }
}
