import 'package:flutter_test/flutter_test.dart';
import 'package:melody/domain/models/media.dart';
import 'package:melody/domain/spotify/spotify_match.dart';

Track _track(String title, String artist, {int seconds = 200}) => Track(
  id: title,
  title: title,
  artists: [NamedRef(id: artist, name: artist)],
  duration: Duration(seconds: seconds),
);

SpotifyTrack _spotify(String name, List<String> artists, {int seconds = 200}) =>
    SpotifyTrack(
      uri: 'spotify:track:$name',
      name: name,
      artists: artists,
      duration: Duration(seconds: seconds),
    );

void main() {
  group('normalize', () {
    test('drops case, accents, brackets, feat. and remaster notes', () {
      expect(SpotifyMatcher.normalize('Gülümse (Live)'), 'gulumse');
      expect(
        SpotifyMatcher.normalize('Yesterday - Remastered 2009'),
        'yesterday',
      );
      expect(SpotifyMatcher.normalize('Song feat. Someone'), 'song');
      expect(SpotifyMatcher.normalize('Şımarık [Radio Edit]'), 'simarik');
      expect(SpotifyMatcher.normalize("Don't Stop"), 'don t stop');
    });
  });

  group('best', () {
    test('picks the same title and artist', () {
      final track = _track('Gülümse', 'Sezen Aksu');
      final found = SpotifyMatcher.best(track, [
        _spotify('Gülümse', ['Someone Else'], seconds: 320),
        _spotify('Gülümse - 2005 Remaster', ['Sezen Aksu'], seconds: 201),
      ]);
      expect(found?.uri, 'spotify:track:Gülümse - 2005 Remaster');
    });

    test('accepts a missing artist when the length matches', () {
      final found = SpotifyMatcher.best(_track('Rare Song', 'Unknown'), [
        _spotify('Rare Song', ['Other Name'], seconds: 202),
      ]);
      expect(found, isNotNull);
    });

    test('refuses a different song or only the same title', () {
      final track = _track('Hello', 'Adele', seconds: 295);
      expect(
        SpotifyMatcher.best(track, [
          _spotify('Goodbye', ['Adele'], seconds: 295),
        ]),
        isNull,
      );
      expect(
        SpotifyMatcher.best(track, [
          _spotify('Hello', ['Lionel Richie'], seconds: 250),
        ]),
        isNull,
      );
    });
  });

  test('queries use the title and the first artist', () {
    final track = _track('Yalnızlık Senfonisi (Live)', 'Sezen Aksu');
    expect(
      SpotifyMatcher.query(track),
      'track:Yalnızlık Senfonisi artist:Sezen Aksu',
    );
    expect(SpotifyMatcher.looseQuery(track), 'Yalnızlık Senfonisi Sezen Aksu');
  });

  test('reads a Web API track', () {
    final t = SpotifyTrack.fromJson(const {
      'uri': 'spotify:track:1',
      'name': 'A',
      'artists': [
        {'name': 'B'},
      ],
      'duration_ms': 1500,
    });
    expect(t.artists, ['B']);
    expect(t.duration, const Duration(milliseconds: 1500));
  });
}
