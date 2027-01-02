import 'dart:async';

import 'package:flutter_movie_app/providers/home_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_adapter.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(
      {'session_id': 's', 'account_id': '1'}));

  test('HomeProvider sets hasError on failure and clears it on retry',
      () async {
    var online = false;
    final provider =
        HomeProvider(apiService: fakeApi((p) => online ? okResponse(p) : null));

    await provider.fetchAllMoviesAndLists();
    expect(provider.hasError, isTrue);
    expect(provider.isLoading, isFalse);

    online = true;
    await provider.fetchAllMoviesAndLists();
    expect(provider.hasError, isFalse);
  });

  test('a successful load fills all four lists', () async {
    final provider = HomeProvider(
        apiService: fakeApi((path) => {
              'results': [
                {
                  'id': switch (path) {
                    '/movie/now_playing' => 1,
                    '/movie/popular' => 2,
                    '/account/1/favorite/movies' => 3,
                    _ => 4,
                  }
                }
              ]
            }));

    await provider.fetchAllMoviesAndLists();

    expect(provider.hasError, isFalse);
    expect(provider.isLoading, isFalse);
    expect(provider.nowPlayingMovies.map((m) => m.id), [1]);
    expect(provider.popularMovies.map((m) => m.id), [2]);
    expect(provider.favoriteMovies, [
      {'id': 3}
    ]);
    expect(provider.watchlistMovies, [
      {'id': 4}
    ]);
  });

  final lists = {
    'favorite': (
      toggle: (HomeProvider p, int id) => p.toggleFavorite(id),
      has: (HomeProvider p, int id) => p.isFavorite(id),
      movies: (HomeProvider p) => p.favoriteMovies,
    ),
    'watchlist': (
      toggle: (HomeProvider p, int id) => p.toggleWatchlist(id),
      has: (HomeProvider p, int id) => p.isInWatchlist(id),
      movies: (HomeProvider p) => p.watchlistMovies,
    ),
  };
  for (final MapEntry(key: name, value: list) in lists.entries) {
    test('toggling the $name adds and then removes the movie', () async {
      final adapter = FakeAdapter((_) => {'status_code': 1});
      final provider = HomeProvider(apiService: apiFor(adapter));

      expect(await list.toggle(provider, 7), isTrue);
      expect(list.has(provider, 7), isTrue);
      expect(list.movies(provider), [
        {'id': 7}
      ]);
      expect(provider.listsVersion, 1);

      expect(await list.toggle(provider, 7), isTrue);
      expect(list.has(provider, 7), isFalse);
      expect(list.movies(provider), isEmpty);
      expect(provider.listsVersion, 2);
      expect(adapter.requests.map((r) => r.data[name]), [true, false]);
    });

    test('a failed $name toggle changes nothing', () async {
      var online = true;
      final provider = HomeProvider(
          apiService: fakeApi((_) => online ? {'status_code': 1} : null));
      var notified = 0;
      provider.addListener(() => notified++);

      online = false;
      expect(await list.toggle(provider, 7), isFalse);
      expect(list.has(provider, 7), isFalse);
      expect(notified, 0);
      expect(provider.listsVersion, 0);

      online = true;
      await list.toggle(provider, 7);
      online = false;
      expect(await list.toggle(provider, 7), isFalse);
      expect(list.has(provider, 7), isTrue);
      expect(provider.listsVersion, 1);
    });

    test('a second $name toggle in flight is ignored', () async {
      final answer = Completer<Object?>();
      final adapter = FakeAdapter((_) => answer.future);
      final provider = HomeProvider(apiService: apiFor(adapter));

      final first = list.toggle(provider, 7);
      final second = list.toggle(provider, 7);
      expect(await second, isTrue, reason: 'nothing failed');
      answer.complete({'status_code': 1});

      expect(await first, isTrue);
      expect(adapter.requests, hasLength(1));
      expect(list.has(provider, 7), isTrue);
    });
  }

  test('a toggle that finishes during a load does not fail', () async {
    final popular = Completer<Object?>();
    final provider = HomeProvider(
        apiService: fakeApi((path) => switch (path) {
              '/movie/popular' => popular.future,
              _ when path.endsWith('/favorite') => {'status_code': 1},
              _ => {'results': []},
            }));

    final load = provider.fetchAllMoviesAndLists();
    expect(await provider.toggleFavorite(7), isTrue);
    popular.complete({'results': []});
    await load;

    expect(provider.hasError, isFalse);
  });

  test('a movie without a release date does not fail the load', () async {
    final provider = HomeProvider(
        apiService: fakeApi((_) => {
              'results': [
                {'id': 1, 'release_date': ''}
              ]
            }));

    await provider.fetchAllMoviesAndLists();

    expect(provider.hasError, isFalse);
    expect(provider.nowPlayingMovies.map((m) => m.id), [1]);
    expect(provider.popularMovies.map((m) => m.id), [1]);
  });
}
