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

  test('a guest load sends no account request and clears old lists', () async {
    final adapter = FakeAdapter((path) => {
          'results': [
            {'id': 3}
          ]
        });
    final provider = HomeProvider(apiService: apiFor(adapter));
    await provider.fetchAllMoviesAndLists();
    expect(provider.hasSession, isTrue);
    expect(provider.favoriteMovies, isNotEmpty);

    SharedPreferences.setMockInitialValues({});
    adapter.requests.clear();
    await provider.fetchAllMoviesAndLists();

    expect(adapter.requests.map((r) => r.path),
        ['/movie/now_playing', '/movie/popular']);
    expect(provider.hasSession, isFalse);
    expect(provider.hasError, isFalse);
    expect(provider.nowPlayingMovies, isNotEmpty);
    expect(provider.favoriteMovies, isEmpty);
    expect(provider.watchlistMovies, isEmpty);
  });

  test('a failed guest load sets hasError', () async {
    SharedPreferences.setMockInitialValues({});
    final provider = HomeProvider(apiService: fakeApi((_) => null));

    await provider.fetchAllMoviesAndLists();

    expect(provider.hasError, isTrue);
    expect(provider.isLoading, isFalse);
  });

  const loggedIn = <String, Object>{'session_id': 's', 'account_id': '1'};
  const movies = {
    'results': [
      {'id': 3}
    ]
  };

  /// A provider whose first request for [path] waits for [answer].
  HomeProvider heldProvider(
      String path, Completer<void> reached, Future<Object?> answer) {
    return HomeProvider(apiService: fakeApi((p) {
      if (p != path || reached.isCompleted) return movies;
      reached.complete();
      return answer;
    }));
  }

  test('a late guest load does not disturb the load after login', () async {
    SharedPreferences.setMockInitialValues({});
    final reached = Completer<void>();
    final answer = Completer<Object?>();
    final provider = heldProvider('/movie/popular', reached, answer.future);

    final guestLoad = provider.fetchAllMoviesAndLists();
    await reached.future;
    SharedPreferences.setMockInitialValues(loggedIn);
    await provider.fetchAllMoviesAndLists();
    answer.complete(movies);
    await guestLoad;

    expect(provider.hasError, isFalse);
    expect(provider.isLoading, isFalse);
    expect(provider.hasSession, isTrue);
    expect(provider.favoriteMovies, isNotEmpty);
    expect(provider.watchlistMovies, isNotEmpty);
  });

  for (final (outcome, body) in [('succeeds', movies), ('fails', null)]) {
    test('a late logged-in load that $outcome does not disturb a guest',
        () async {
      final reached = Completer<void>();
      final answer = Completer<Object?>();
      final provider =
          heldProvider('/account/1/favorite/movies', reached, answer.future);

      final oldLoad = provider.fetchAllMoviesAndLists();
      await reached.future;
      SharedPreferences.setMockInitialValues({});
      await provider.fetchAllMoviesAndLists();
      answer.complete(body);
      await oldLoad;

      expect(provider.hasError, isFalse);
      expect(provider.isLoading, isFalse);
      expect(provider.hasSession, isFalse);
      expect(provider.favoriteMovies, isEmpty);
      expect(provider.watchlistMovies, isEmpty);
    });
  }

  final additions = {
    'addToFavorite': (
      add: (HomeProvider p, int id) => p.addToFavorite(id),
      list: (HomeProvider p) => p.favoriteMovies,
    ),
    'addToWatchlist': (
      add: (HomeProvider p, int id) => p.addToWatchlist(id),
      list: (HomeProvider p) => p.watchlistMovies,
    ),
  };
  for (final MapEntry(key: name, value: addition) in additions.entries) {
    test('$name adds the id once on success', () async {
      final provider =
          HomeProvider(apiService: fakeApi((_) => {'status_code': 1}));

      await addition.add(provider, 7);
      await addition.add(provider, 7);

      expect(addition.list(provider), [
        {'id': 7}
      ]);
    });

    test('$name changes nothing on failure', () async {
      final provider = HomeProvider(apiService: fakeApi((_) => null));
      var notified = false;
      provider.addListener(() => notified = true);

      await addition.add(provider, 7);

      expect(addition.list(provider), isEmpty);
      expect(notified, isFalse);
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
