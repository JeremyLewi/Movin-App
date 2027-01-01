import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_adapter.dart';

void main() {
  final api = fakeApi((_) => null);

  setUp(() => SharedPreferences.setMockInitialValues(
      {'session_id': 's', 'account_id': '1'}));

  final reads = <String, Future<Object?> Function()>{
    'fetchNowPlaying': api.fetchNowPlaying,
    'fetchPopularMovies': api.fetchPopularMovies,
    'fetchMovieDetail': () => api.fetchMovieDetail(1),
    'fetchSimilarMovies': () => api.fetchSimilarMovies(1),
    'fetchFavoriteMovies': () => api.fetchFavoriteMovies('1', 's'),
    'fetchWatchlistMovies': () => api.fetchWatchlistMovies('1', 's'),
    'fetchAccountDetailsById': () => api.fetchAccountDetailsById('1', 's'),
  };
  for (final read in reads.entries) {
    test('${read.key} throws on an error response', () async {
      await expectLater(read.value(), throwsA(anything));
    });
  }

  test('other calls still return their fallback', () async {
    expect(await api.fetchRequestToken(), isEmpty);
    expect(await api.createSession('t'), isEmpty);
    expect(await api.fetchAccountDetails('s'), isEmpty);
    expect(await api.addFavoriteMovie(1), isFalse);
    expect(await api.addWatchlistMovie(1), isFalse);
    expect(await api.isFavoriteMovie(1), isFalse);
    expect(await api.isWatchlistMovie(1), isFalse);
  });
}
