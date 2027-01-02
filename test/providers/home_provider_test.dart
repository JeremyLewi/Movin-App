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
      set: (HomeProvider p, int id, bool add) => p.setFavorite(id, add),
      has: (HomeProvider p, int id) => p.isFavorite(id),
      movies: (HomeProvider p) => p.favoriteMovies,
    ),
    'watchlist': (
      set: (HomeProvider p, int id, bool add) => p.setWatchlist(id, add),
      has: (HomeProvider p, int id) => p.isInWatchlist(id),
      movies: (HomeProvider p) => p.watchlistMovies,
    ),
  };
  for (final MapEntry(key: name, value: list) in lists.entries) {
    test('the movie can be added to the $name and removed again', () async {
      final adapter = FakeAdapter((_) => {'status_code': 1});
      final provider = HomeProvider(apiService: apiFor(adapter));

      expect(await list.set(provider, 7, true), isTrue);
      expect(list.has(provider, 7), isTrue);
      expect(list.movies(provider), [
        {'id': 7}
      ]);
      expect(provider.listsVersion, 1);

      expect(await list.set(provider, 7, false), isTrue);
      expect(list.has(provider, 7), isFalse);
      expect(list.movies(provider), isEmpty);
      expect(provider.listsVersion, 2);
      expect(adapter.requests.map((r) => r.data[name]), [true, false]);
    });

    test('a failed $name change changes nothing', () async {
      var online = true;
      final provider = HomeProvider(
          apiService: fakeApi((_) => online ? {'status_code': 1} : null));
      var notified = 0;
      provider.addListener(() => notified++);

      online = false;
      expect(await list.set(provider, 7, true), isFalse);
      expect(list.has(provider, 7), isFalse);
      expect(notified, 0);
      expect(provider.listsVersion, 0);

      online = true;
      await list.set(provider, 7, true);
      online = false;
      expect(await list.set(provider, 7, false), isFalse);
      expect(list.has(provider, 7), isTrue);
      expect(provider.listsVersion, 1);
    });

    test('asking for the current $name state sends nothing', () async {
      final adapter = FakeAdapter((_) => {'status_code': 1});
      final provider = HomeProvider(apiService: apiFor(adapter));

      expect(await list.set(provider, 7, false), isTrue);
      expect(adapter.requests, isEmpty);

      await list.set(provider, 7, true);
      expect(await list.set(provider, 7, true), isTrue);
      expect(adapter.requests, hasLength(1));
      expect(provider.listsVersion, 1);
    });

    test('a second $name change in flight is ignored', () async {
      final answer = Completer<Object?>();
      final adapter = FakeAdapter((_) => answer.future);
      final provider = HomeProvider(apiService: apiFor(adapter));

      final first = list.set(provider, 7, true);
      final second = list.set(provider, 7, true);
      expect(await second, isTrue, reason: 'nothing failed');
      answer.complete({'status_code': 1});

      expect(await first, isTrue);
      expect(adapter.requests, hasLength(1));
      expect(list.has(provider, 7), isTrue);
    });
  }

  for (final MapEntry(key: name, value: list) in lists.entries) {
    test('a $name change during a load is not overwritten by it', () async {
      final reading = Completer<void>();
      final staleAnswer = Completer<Object?>();
      var reads = 0;
      final provider = HomeProvider(apiService: fakeApi((path) {
        if (path == '/account/1/$name') return {'status_code': 1};
        if (path != '/account/1/$name/movies') return {'results': []};
        // The first read was sent before the change, the next one after it.
        if (++reads > 1) {
          return {
            'results': [
              {'id': 7}
            ]
          };
        }
        reading.complete();
        return staleAnswer.future;
      }));

      final load = provider.fetchAllMoviesAndLists();
      await reading.future;
      expect(await list.set(provider, 7, true), isTrue);
      staleAnswer.complete({'results': []});
      await load;

      expect(provider.hasError, isFalse);
      expect(list.has(provider, 7), isTrue);
    });
  }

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
