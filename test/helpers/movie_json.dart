/// A movie as TMDB lists it.
const movieJson = <String, dynamic>{
  'adult': false,
  'backdrop_path': '/backdrop.jpg',
  'genre_ids': [18, 53],
  'id': 550,
  'original_language': 'en',
  'original_title': 'Fight Club',
  'overview': 'An office worker meets a soap maker.',
  'popularity': 61,
  'poster_path': '/poster.jpg',
  'release_date': '1999-10-15',
  'title': 'Fight Club',
  'video': false,
  'vote_average': 8.4,
  'vote_count': 26000,
};

/// Every field of [movieJson] present but null.
final nullMovieJson = <String, dynamic>{
  for (final key in movieJson.keys) key: null,
};
