import 'package:flutter/material.dart';
import 'package:flutter_movie_app/core/constants/app_routes.dart';
import 'package:flutter_movie_app/core/constants/app_strings.dart';
import 'package:flutter_movie_app/ui/widgets/movie_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_adapter.dart';
import '../../helpers/widget_helpers.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(
      {'session_id': 's', 'account_id': '1'}));

  /// Shows the card of movie 7, which is in the given lists.
  Future<FakeAdapter> pumpCard(WidgetTester tester,
      {bool favorite = false, bool watchlist = false}) async {
    Map<String, Object> listOf(bool listed) => {
          'results': [
            if (listed) {'id': 7}
          ]
        };
    final adapter = FakeAdapter((path) => switch (path) {
          '/account/1/favorite/movies' => listOf(favorite),
          '/account/1/watchlist/movies' => listOf(watchlist),
          _ => {'status_code': 1},
        });
    await tester.pumpWidget(MaterialApp(
      routes: {AppRoutes.login: (_) => const Scaffold(body: Text(loginMarker))},
      home: Scaffold(
        body: MovieCard(
          movieId: 7,
          imageUrl: 'https://example.com/poster.jpg',
          title: 'Fight Club',
          year: '1999',
          rating: 8.4,
          apiService: apiFor(adapter),
        ),
      ),
    ));
    await settle(tester);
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

  testWidgets('menu shows a favorite movie as already added', (tester) async {
    await pumpCard(tester, favorite: true);
    await openMenu(tester);

    expect(find.text(AppStrings.alreadyInFavorites), findsOneWidget);
    expect(find.text(AppStrings.addToWatchlist), findsOneWidget);
  });

  testWidgets('menu shows a watchlist movie as already added', (tester) async {
    await pumpCard(tester, watchlist: true);
    await openMenu(tester);

    expect(find.text(AppStrings.alreadyInWatchlist), findsOneWidget);
    expect(find.text(AppStrings.addToFavorites), findsOneWidget);
  });

  for (final (list, add, added) in [
    ('favorite', AppStrings.addToFavorites, AppStrings.alreadyInFavorites),
    ('watchlist', AppStrings.addToWatchlist, AppStrings.alreadyInWatchlist),
  ]) {
    testWidgets('adding to the $list sends the request and changes the label',
        (tester) async {
      final adapter = await pumpCard(tester);
      adapter.requests.clear();

      await openMenu(tester);
      await tester.tap(find.text(add));
      await settle(tester);

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/account/1/$list');
      expect(request.queryParameters, {'session_id': 's'});
      expect(request.data, {'media_type': 'movie', 'media_id': 7, list: true});

      await openMenu(tester);
      expect(find.text(added), findsOneWidget);
      expect(find.text(add), findsNothing);
    });
  }

  for (final item in [
    AppStrings.addToFavorites,
    AppStrings.addToWatchlist,
  ]) {
    testWidgets('a guest tapping "$item" is asked to log in', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final adapter = await pumpCard(tester);
      await openMenu(tester);
      await tester.tap(find.text(item));
      await settle(tester);

      expect(find.text(AppStrings.loginRequiredTitle), findsOneWidget);
      expect(adapter.requests, isEmpty);

      await tester.tap(find.text(AppStrings.notNow));
      await settle(tester);
      expect(find.text(AppStrings.loginRequiredTitle), findsNothing);

      await openMenu(tester);
      expect(find.text(item), findsOneWidget);
    });
  }

  testWidgets('a guest can open login and come back', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await pumpCard(tester);
    await openMenu(tester);
    await tester.tap(find.text(AppStrings.addToFavorites));
    await settle(tester);

    await tester.tap(find.text(AppStrings.logIn));
    await settle(tester);
    expect(find.text(loginMarker), findsOneWidget);

    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await settle(tester);
    expect(find.text('Fight Club'), findsOneWidget);
    expect(find.text(AppStrings.loginRequiredTitle), findsNothing);
  });
}
