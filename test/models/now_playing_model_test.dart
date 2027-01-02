import 'package:flutter_movie_app/models/now_playing_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/movie_json.dart';

void main() {
  test('NowPlayingResult parses a TMDB movie', () {
    final movie = NowPlayingResult.fromMap(movieJson);

    expect(movie.id, 550);
    expect(movie.title, 'Fight Club');
    expect(movie.originalTitle, 'Fight Club');
    expect(movie.originalLanguage, 'en');
    expect(movie.overview, 'An office worker meets a soap maker.');
    expect(movie.posterPath, '/poster.jpg');
    expect(movie.backdropPath, '/backdrop.jpg');
    expect(movie.genreIds, [18, 53]);
    expect(movie.releaseDate, DateTime(1999, 10, 15));
    expect(movie.popularity, 61.0);
    expect(movie.voteAverage, 8.4);
    expect(movie.voteCount, 26000);
    expect(movie.adult, isFalse);
    expect(movie.video, isFalse);
  });

  test('NowPlayingResult accepts missing and null fields', () {
    for (final json in [<String, dynamic>{}, nullMovieJson]) {
      final movie = NowPlayingResult.fromMap(json);

      expect(movie.id, isNull);
      expect(movie.title, isNull);
      expect(movie.posterPath, isNull);
      expect(movie.releaseDate, isNull);
      expect(movie.popularity, isNull);
      expect(movie.voteAverage, isNull);
      expect(movie.genreIds, isEmpty);
    }
  });

  test('NowPlayingResult has no date for an empty or invalid one', () {
    for (final date in ['', 'soon']) {
      final movie =
          NowPlayingResult.fromMap({...movieJson, 'release_date': date});

      expect(movie.releaseDate, isNull, reason: '"$date"');
      expect(movie.title, 'Fight Club');
    }
  });
}
