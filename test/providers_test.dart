import 'dart:async';

import 'package:flutter_movie_app/providers/detail_provider.dart';
import 'package:flutter_movie_app/providers/home_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_adapter.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(
      {'session_id': 's', 'account_id': '1'}));

  group('DetailProvider', () {
    test('a failed detail call sets hasError, and retry recovers', () async {
      var online = false;
      final provider = DetailProvider(
          apiService: fakeApi((p) => online ? okResponse(p) : null));

      await provider.fetchAllDetails(1);
      expect(provider.hasError, isTrue);
      expect(provider.movieDetail, isNull);

      online = true;
      await provider.fetchAllDetails(1);
      expect(provider.hasError, isFalse);
      expect(provider.movieDetail?.id, 1);
    });

    test('a failed similar call does not block the detail', () async {
      final provider = DetailProvider(
          apiService:
              fakeApi((p) => p.endsWith('/similar') ? null : okResponse(p)));

      await provider.fetchAllDetails(1);

      expect(provider.hasError, isFalse);
      expect(provider.movieDetail?.id, 1);
      expect(provider.similarMovies, isEmpty);
    });

    test('a new fetch clears the previous movie', () async {
      final provider = DetailProvider(
          apiService: fakeApi((p) => p.endsWith('/similar')
              ? {
                  'results': [
                    {'id': 9}
                  ]
                }
              : okResponse(p)));
      await provider.fetchAllDetails(1);
      expect(provider.similarMovies, isNotEmpty);

      final pending = provider.fetchAllDetails(2);
      expect(provider.movieDetail, isNull);
      expect(provider.similarMovies, isEmpty);
      await pending;
      expect(provider.movieDetail?.id, 2);
    });

    test('a late answer for the previous movie is ignored', () async {
      final late = Completer<void>();
      final provider = DetailProvider(
          apiService: fakeApi((p) => p == '/movie/1'
              ? late.future.then((_) => okResponse(p))
              : okResponse(p)));

      final first = provider.fetchAllDetails(1);
      await provider.fetchAllDetails(2);
      late.complete();
      await first;

      expect(provider.movieDetail?.id, 2);
    });
  });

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
}
