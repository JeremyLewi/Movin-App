import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_movie_app/core/constants/app_strings.dart';
import 'package:flutter_movie_app/providers/home_provider.dart';
import 'package:flutter_movie_app/ui/screens/profile_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_adapter.dart';
import '../../helpers/movie_json.dart';
import '../../helpers/widget_helpers.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(
      {'session_id': 's', 'account_id': '1'}));

  Widget build(Object? Function(String) handler, {HomeProvider? home}) =>
      ChangeNotifierProvider(
        create: (_) => home ?? HomeProvider(apiService: fakeApi(handler)),
        child: screenApp(ProfileScreen(apiService: fakeApi(handler))),
      );

  /// TMDB with movie 550 in the favorites until it is removed.
  ({Object? Function(String) handler, void Function() failReads}) server() {
    var listed = true;
    var readsFail = false;
    return (
      handler: (path) {
        if (path == '/account/1/favorite') {
          listed = false;
          return {'status_code': 13};
        }
        if (readsFail) return null;
        if (path == '/account/1/favorite/movies') {
          return {
            'results': [if (listed) movieJson]
          };
        }
        return okResponse(path);
      },
      failReads: () => readsFail = true,
    );
  }

  Future<void> removeFavorite(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.more_vert));
    await settle(tester);
    await tester.tap(find.text(AppStrings.removeFromFavorites));
    await settle(tester);
  }

  /// A loaded profile that lists movie 550 as a favorite.
  Future<void> pumpWithFavorite(
      WidgetTester tester, Object? Function(String) handler) async {
    useTallSurface(tester);
    final home = HomeProvider(apiService: fakeApi(handler));
    // Real async: the requests cannot finish under the fake test clock alone.
    await tester.runAsync(home.fetchAllMoviesAndLists);
    await tester.pumpWidget(build(handler, home: home));
    await settle(tester);
    expect(find.text('Fight Club'), findsOneWidget);
  }

  testWidgets('a removed favorite leaves the list without a spinner',
      (tester) async {
    await pumpWithFavorite(tester, server().handler);

    await tester.tap(find.byIcon(Icons.more_vert));
    await settle(tester);
    await tester.tap(find.text(AppStrings.removeFromFavorites));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('tester'), findsOneWidget);
    }

    expect(find.text('Fight Club'), findsNothing);
    await removeScreen(tester);
  });

  testWidgets('a failed refresh keeps the current content', (tester) async {
    final tmdb = server();
    await pumpWithFavorite(tester, tmdb.handler);

    tmdb.failReads();
    await removeFavorite(tester);

    expect(find.text('Fight Club'), findsOneWidget);
    expect(find.text('tester'), findsOneWidget);
    expect(find.text(AppStrings.errorFetchingProfile), findsNothing);
    await removeScreen(tester);
  });

  testWidgets('ProfileScreen shows a retry on failure and recovers',
      (tester) async {
    var online = false;
    await tester.pumpWidget(build((p) => online ? okResponse(p) : null));
    await settle(tester);
    expect(find.text(AppStrings.errorFetchingProfile), findsOneWidget);

    online = true;
    await tester.tap(find.text(AppStrings.retry));
    await settle(tester);
    expect(find.text(AppStrings.errorFetchingProfile), findsNothing);
    expect(find.text('tester'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('ProfileScreen can go back to login', (tester) async {
    await tester.pumpWidget(build((_) => null));
    await settle(tester);

    await tester.tap(find.text(AppStrings.logInAgain));
    await settle(tester);

    expect(find.text(loginMarker), findsOneWidget);
    expect(
        tester.state<NavigatorState>(find.byType(Navigator)).canPop(), isFalse);
  });

  testWidgets('a card offers removal when only the Home load failed',
      (tester) async {
    useTallSurface(tester);
    Object? handler(String path) => switch (path) {
          '/movie/now_playing' => null,
          '/account/1/favorite/movies' => {
              'results': [movieJson]
            },
          _ => okResponse(path),
        };
    final home = HomeProvider(apiService: fakeApi(handler));
    await tester.runAsync(home.fetchAllMoviesAndLists);
    expect(home.hasError, isTrue);

    await tester.pumpWidget(build(handler, home: home));
    await settle(tester);
    await tester.tap(find.byIcon(Icons.more_vert));
    await settle(tester);

    expect(find.text(AppStrings.removeFromFavorites), findsOneWidget);
    expect(home.listsVersion, 0);
    await removeScreen(tester);
  });

  testWidgets('a change made while the profile loads is kept', (tester) async {
    useTallSurface(tester);
    final watchlist = Completer<Object?>();
    var reads = 0;
    // The reload after the change fails, so only the older answers arrive.
    FutureOr<Object?> handler(String path) => switch (path) {
          '/account/1/watchlist/movies' =>
            ++reads == 1 ? watchlist.future : null,
          '/account/1/favorite' => {'status_code': 1},
          _ => okResponse(path),
        };
    final home = HomeProvider(apiService: fakeApi(handler));
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: home,
      child: screenApp(ProfileScreen(apiService: fakeApi(handler))),
    ));
    await settle(tester);

    // The favorites, read before this change, are still empty.
    final change = home.setFavorite(550, true);
    await settle(tester);
    expect(await change, isTrue);
    watchlist.complete({'results': []});
    await settle(tester);

    expect(home.isFavorite(550), isTrue);
    await removeScreen(tester);
  });

  for (final (name, date) in [
    ('a missing', <String, Object>{}),
    ('an empty', <String, Object>{'release_date': ''}),
  ]) {
    testWidgets('a favorite movie with $name release date shows N/A',
        (tester) async {
      useTallSurface(tester);
      final incomplete = {...movieJson, 'title': 'Incomplete'}
        ..remove('release_date')
        ..addAll(date);
      await tester.pumpWidget(build((path) => switch (path) {
            '/account/1/favorite/movies' => {
                'results': [
                  incomplete,
                  {...movieJson, 'id': 551},
                ]
              },
            '/account/1/watchlist/movies' => {'results': []},
            _ => okResponse(path),
          }));
      await settle(tester);

      expect(find.text('Incomplete'), findsOneWidget);
      expect(find.text('N/A'), findsOneWidget);
      expect(find.text('Fight Club'), findsOneWidget);
      expect(find.text('1999'), findsOneWidget);
      await removeScreen(tester);
    });
  }
}
