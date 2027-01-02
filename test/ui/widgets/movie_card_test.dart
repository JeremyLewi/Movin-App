import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_movie_app/core/constants/app_strings.dart';
import 'package:flutter_movie_app/providers/home_provider.dart';
import 'package:flutter_movie_app/ui/widgets/movie_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_adapter.dart';
import '../../helpers/widget_helpers.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(
      {'session_id': 's', 'account_id': '1'}));

  /// Shows the card of movie 7, which is in the given lists. Writes fail when
  /// [writesFail], or wait for [write].
  Future<FakeAdapter> pumpCard(WidgetTester tester,
      {bool favorite = false,
      bool watchlist = false,
      bool writesFail = false,
      Future<Object?>? write}) async {
    Map<String, Object> listOf(bool listed) => {
          'results': [
            if (listed) {'id': 7}
          ]
        };
    final adapter = FakeAdapter((path) => switch (path) {
          '/account/1/favorite/movies' => listOf(favorite),
          '/account/1/watchlist/movies' => listOf(watchlist),
          '/movie/now_playing' || '/movie/popular' => listOf(false),
          _ => write ?? (writesFail ? null : {'status_code': 1}),
        });
    final provider = HomeProvider(apiService: apiFor(adapter));
    // Real async: the requests cannot finish under the fake test clock alone.
    await tester.runAsync(provider.fetchAllMoviesAndLists);
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: provider,
      child: const MaterialApp(
        home: Scaffold(
          body: MovieCard(
            movieId: 7,
            imageUrl: 'https://example.com/poster.jpg',
            title: 'Fight Club',
            year: '1999',
            rating: 8.4,
          ),
        ),
      ),
    ));
    await settle(tester);
    adapter.requests.clear();
    return adapter;
  }

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.more_vert));
    await settle(tester);
  }

  testWidgets('shows title, year and rating', (tester) async {
    await pumpCard(tester);

    expect(find.text('Fight Club'), findsOneWidget);
    expect(find.text('1999'), findsOneWidget);
    expect(find.text('8.4'), findsOneWidget);
  });

  testWidgets('menu offers to remove a favorite movie', (tester) async {
    await pumpCard(tester, favorite: true);
    await openMenu(tester);

    expect(find.text(AppStrings.removeFromFavorites), findsOneWidget);
    expect(find.text(AppStrings.addToWatchlist), findsOneWidget);
  });

  testWidgets('menu offers to remove a watchlist movie', (tester) async {
    await pumpCard(tester, watchlist: true);
    await openMenu(tester);

    expect(find.text(AppStrings.removeFromWatchlist), findsOneWidget);
    expect(find.text(AppStrings.addToFavorites), findsOneWidget);
  });

  for (final (list, add, remove, failure) in [
    (
      'favorite',
      AppStrings.addToFavorites,
      AppStrings.removeFromFavorites,
      AppStrings.favoritesUpdateFailed
    ),
    (
      'watchlist',
      AppStrings.addToWatchlist,
      AppStrings.removeFromWatchlist,
      AppStrings.watchlistUpdateFailed
    ),
  ]) {
    testWidgets(
        '"$add" tapped after an add in flight has finished removes nothing',
        (tester) async {
      final answer = Completer<Object?>();
      final adapter = await pumpCard(tester, write: answer.future);
      await openMenu(tester);
      await tester.tap(find.text(add));
      await settle(tester);

      await openMenu(tester);
      answer.complete({'status_code': 1});
      await settle(tester);
      await tester.tap(find.text(add));
      await settle(tester);

      expect(adapter.requests.map((r) => r.data[list]), [true]);
      await openMenu(tester);
      expect(find.text(remove), findsOneWidget);
    });

    for (final listed in [false, true]) {
      final (before, after) = listed ? (remove, add) : (add, remove);

      testWidgets('"$before" sends the request and changes the label',
          (tester) async {
        final adapter = await pumpCard(tester,
            favorite: listed && list == 'favorite',
            watchlist: listed && list == 'watchlist');

        await openMenu(tester);
        await tester.tap(find.text(before));
        await settle(tester);

        final request = adapter.requests.single;
        expect(request.path, '/account/1/$list');
        expect(request.data,
            {'media_type': 'movie', 'media_id': 7, list: !listed});
        expect(find.byType(SnackBar), findsNothing);

        await openMenu(tester);
        expect(find.text(after), findsOneWidget);
        expect(find.text(before), findsNothing);
      });

      testWidgets('a failed "$before" keeps the label and says so',
          (tester) async {
        await pumpCard(tester,
            favorite: listed && list == 'favorite',
            watchlist: listed && list == 'watchlist',
            writesFail: true);

        await openMenu(tester);
        await tester.tap(find.text(before));
        await settle(tester);
        expect(find.text(failure), findsOneWidget);

        await openMenu(tester);
        expect(find.text(before), findsOneWidget);
      });
    }
  }
}
