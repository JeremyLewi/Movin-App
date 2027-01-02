import 'package:flutter_movie_app/services/api_service.dart';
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
    expect(await api.setFavoriteMovie(1, true), isFalse);
    expect(await api.setWatchlistMovie(1, true), isFalse);
  });

  final writes = <String, Future<bool> Function(ApiService, bool)>{
    'favorite': (api, value) => api.setFavoriteMovie(7, value),
    'watchlist': (api, value) => api.setWatchlistMovie(7, value),
  };
  for (final MapEntry(key: list, value: write) in writes.entries) {
    for (final value in [true, false]) {
      test('setting $list to $value sends it in the body', () async {
        final adapter = FakeAdapter((_) => {'status_code': 1});

        expect(await write(apiFor(adapter), value), isTrue);

        final request = adapter.requests.single;
        expect(request.method, 'POST');
        expect(request.path, '/account/1/$list');
        expect(request.queryParameters, {'session_id': 's'});
        expect(
            request.data, {'media_type': 'movie', 'media_id': 7, list: value});
      });
    }

    for (final (code, success) in [
      (1, true),
      (12, true),
      (13, true),
      (34, false)
    ]) {
      test('$list status code $code means success: $success', () async {
        final api = fakeApi((_) => {'status_code': code});

        expect(await write(api, true), success);
        expect(await write(api, false), success);
      });
    }

    test('$list fails on an error response', () async {
      expect(await write(fakeApi((_) => null), false), isFalse);
    });
  }
}
