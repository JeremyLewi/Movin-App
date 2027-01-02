import 'package:flutter/material.dart';
import 'package:flutter_movie_app/core/constants/app_routes.dart';
import 'package:flutter_movie_app/core/constants/app_strings.dart';
import 'package:flutter_movie_app/providers/home_provider.dart';
import 'package:flutter_movie_app/ui/widgets/movie_carousel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_adapter.dart';
import '../../helpers/movie_json.dart';
import '../../helpers/widget_helpers.dart';

final _poster = find.byWidgetPredicate((widget) =>
    widget is Container &&
    widget.decoration is BoxDecoration &&
    (widget.decoration! as BoxDecoration).image != null);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(
      {'session_id': 's', 'account_id': '1'}));

  /// Shows a loaded carousel of two movies.
  Future<FakeAdapter> pumpCarousel(WidgetTester tester,
      {Map<String, dynamic> first = movieJson}) async {
    ignoreNetworkImageErrors();
    final adapter = FakeAdapter((path) => switch (path) {
          '/movie/now_playing' => {
              'results': [
                first,
                {...movieJson, 'id': 551, 'title': 'Second'},
              ]
            },
          _ when path.startsWith('/account/') && !path.endsWith('/movies') => {
              'status_code': 1
            },
          _ => {'results': []},
        });
    final provider = HomeProvider(apiService: apiFor(adapter));
    // Real async: the requests cannot finish under the fake test clock alone.
    await tester.runAsync(provider.fetchAllMoviesAndLists);

    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: provider,
      child: MaterialApp(
        routes: {
          AppRoutes.login: (_) => const Scaffold(body: Text(loginMarker))
        },
        home:
            const Scaffold(body: SizedBox(height: 550, child: MovieCarousel())),
      ),
    ));
    await tester.pump();
    adapter.requests.clear();
    return adapter;
  }

  /// Removes the carousel so that its timer stops.
  Future<void> remove(WidgetTester tester) =>
      tester.pumpWidget(const SizedBox());

  testWidgets('shows the movie', (tester) async {
    await pumpCarousel(tester);

    expect(find.text('Fight Club'), findsOneWidget);
    expect(find.text('1999'), findsWidgets);
    expect(find.text('8.4'), findsWidgets);
    await remove(tester);
  });

  testWidgets('tapping the poster opens and closes the overlay',
      (tester) async {
    await pumpCarousel(tester);
    expect(find.text(AppStrings.viewDetails), findsNothing);

    await tester.tap(_poster.first);
    await tester.pump();
    expect(find.text(AppStrings.viewDetails), findsOneWidget);
    expect(find.text(AppStrings.addToWatchlist), findsOneWidget);

    // Beside the buttons in the middle.
    await tester.tapAt(tester.getTopLeft(_poster.first) + const Offset(40, 40));
    await tester.pump();
    expect(find.text(AppStrings.viewDetails), findsNothing);
    await remove(tester);
  });

  testWidgets('the heart adds the movie to favorites', (tester) async {
    final adapter = await pumpCarousel(tester);

    await tester.tap(find.byIcon(Icons.favorite_border).first);
    await settle(tester);

    expect(adapter.requests.single.path, '/account/1/favorite');
    expect(adapter.requests.single.data['media_id'], 550);
    expect(find.byIcon(Icons.favorite), findsOneWidget);
    await remove(tester);
  });

  testWidgets('the overlay adds the movie to the watchlist', (tester) async {
    final adapter = await pumpCarousel(tester);

    await tester.tap(_poster.first);
    await tester.pump();
    await tester.tap(find.text(AppStrings.addToWatchlist));
    await settle(tester);

    expect(adapter.requests.single.path, '/account/1/watchlist');
    expect(adapter.requests.single.data['media_id'], 550);
    expect(find.text(AppStrings.alreadyInWatchlist), findsOneWidget);
    await remove(tester);
  });

  for (final overlay in [false, true]) {
    final button = overlay ? 'watchlist button' : 'heart';

    testWidgets('a guest tapping the $button is asked to log in',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final adapter = await pumpCarousel(tester);

      if (overlay) {
        await tester.tap(_poster.first);
        await tester.pump();
        await tester.tap(find.text(AppStrings.addToWatchlist));
      } else {
        await tester.tap(find.byIcon(Icons.favorite_border).first);
      }
      await settle(tester);

      expect(find.text(AppStrings.loginRequiredTitle), findsOneWidget);
      expect(adapter.requests, isEmpty);

      await tester.tap(find.text(AppStrings.notNow));
      await settle(tester);
      expect(find.text(AppStrings.loginRequiredTitle), findsNothing);
      expect(find.byIcon(Icons.favorite), findsNothing);
      await remove(tester);
    });
  }

  testWidgets('a guest can log in after the carousel has moved on',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await pumpCarousel(tester);
    await tester.tap(find.byIcon(Icons.favorite_border).first);
    await settle(tester);
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);

    await tester.tap(find.text(AppStrings.logIn));
    await settle(tester);
    expect(find.text(loginMarker), findsOneWidget);

    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await settle(tester);
    expect(find.text('Second'), findsOneWidget);
    await remove(tester);
  });

  testWidgets('moves to the next movie after 5 seconds', (tester) async {
    await pumpCarousel(tester);
    final pages = tester.widget<PageView>(find.byType(PageView)).controller!;

    await tester.pump(const Duration(seconds: 4));
    expect(pages.page, 0);

    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(pages.page, 1);
    await remove(tester);
  });

  for (final (field, title) in [
    ('poster_path', 'Fight Club'),
    ('title', 'No Title'),
  ]) {
    testWidgets('a movie with a null $field does not break the carousel',
        (tester) async {
      await pumpCarousel(tester, first: {...movieJson, field: null});

      expect(find.text(title), findsOneWidget);
      expect(find.text('Second'), findsOneWidget);
      await remove(tester);
    });
  }

  testWidgets('a movie without a date fits on a narrow phone', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(360, 800);
    addTearDown(tester.view.reset);

    await pumpCarousel(tester, first: {...movieJson, 'release_date': ''});

    expect(find.text('Fight Club'), findsOneWidget);
    expect(find.text(AppStrings.unknownReleaseDate), findsOneWidget);
    expect(tester.takeException(), isNull);
    await remove(tester);
  });
}
