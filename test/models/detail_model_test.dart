import 'package:flutter_movie_app/models/detail_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/movie_json.dart';

void main() {
  test('Detail parses a TMDB movie', () {
    final detail = Detail.fromMap({
      ...movieJson,
      'belongs_to_collection': {
        'id': 1,
        'name': 'Collection',
        'poster_path': '/c.jpg',
        'backdrop_path': '/cb.jpg',
      },
      'budget': 63000000,
      'genres': [
        {'id': 18, 'name': 'Drama'}
      ],
      'homepage': 'https://example.com',
      'imdb_id': 'tt0137523',
      'origin_country': ['US'],
      'production_companies': [
        {
          'id': 508,
          'logo_path': null,
          'name': 'Regency',
          'origin_country': 'US'
        }
      ],
      'production_countries': [
        {'iso_3166_1': 'US', 'name': 'United States of America'}
      ],
      'revenue': 100853753,
      'runtime': 139,
      'spoken_languages': [
        {'english_name': 'English', 'iso_639_1': 'en', 'name': 'English'}
      ],
      'status': 'Released',
      'tagline': 'Mischief. Mayhem. Soap.',
    });

    expect(detail.id, 550);
    expect(detail.title, 'Fight Club');
    expect(detail.posterPath, '/poster.jpg');
    expect(detail.overview, 'An office worker meets a soap maker.');
    expect(detail.releaseDate, DateTime(1999, 10, 15));
    expect(detail.popularity, 61.0);
    expect(detail.voteAverage, 8.4);
    expect(detail.runtime, 139);
    expect(detail.budget, 63000000);
    expect(detail.revenue, 100853753);
    expect(detail.imdbId, 'tt0137523');
    expect(detail.status, 'Released');
    expect(detail.tagline, 'Mischief. Mayhem. Soap.');
    expect(detail.belongsToCollection?.name, 'Collection');
    expect(detail.genres?.single.name, 'Drama');
    expect(detail.originCountry, ['US']);
    expect(detail.productionCompanies?.single.name, 'Regency');
    expect(detail.productionCountries?.single.iso31661, 'US');
    expect(detail.spokenLanguages?.single.englishName, 'English');
  });

  test('Detail accepts missing and null fields', () {
    final nulls = <String, dynamic>{
      ...nullMovieJson,
      'belongs_to_collection': null,
      'genres': null,
      'origin_country': null,
      'production_companies': null,
      'production_countries': null,
      'spoken_languages': null,
    };
    for (final json in [<String, dynamic>{}, nulls]) {
      final detail = Detail.fromMap(json);

      expect(detail.id, isNull);
      expect(detail.title, isNull);
      expect(detail.releaseDate, isNull);
      expect(detail.voteAverage, isNull);
      expect(detail.belongsToCollection, isNull);
      expect(detail.genres, isEmpty);
      expect(detail.originCountry, isEmpty);
      expect(detail.productionCompanies, isEmpty);
      expect(detail.productionCountries, isEmpty);
      expect(detail.spokenLanguages, isEmpty);
    }
  });

  test('Detail has no date for an empty or invalid one', () {
    for (final date in ['', 'soon']) {
      final detail = Detail.fromMap({...movieJson, 'release_date': date});

      expect(detail.releaseDate, isNull, reason: '"$date"');
      expect(detail.title, 'Fight Club');
    }
  });
}
