import 'package:flutter/material.dart';
import 'package:flutter_movie_app/core/constants/app_strings.dart';
import 'package:flutter_movie_app/providers/detail_provider.dart';
import 'package:flutter_movie_app/providers/home_provider.dart';
import 'package:flutter_movie_app/ui/screens/detail_screen.dart';
import 'package:flutter_movie_app/ui/screens/home_screen.dart';
import 'package:flutter_movie_app/ui/screens/profile_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_adapter.dart';

const _loginMarker = 'login route';

Widget _app(Widget screen) => MaterialApp(
      home: screen,
      routes: {AppStrings.loginRoute: (_) => const Text(_loginMarker)},
    );

/// Lets the fake requests finish. pumpAndSettle would hang on spinners and on
/// the carousel timer.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(
      {'session_id': 's', 'account_id': '1'}));

  testWidgets('DetailScreen shows a retry on failure and recovers',
      (tester) async {
    var online = false;
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => DetailProvider(
          apiService: fakeApi((p) => online ? okResponse(p) : null)),
      child: _app(const DetailScreen(movieId: 1)),
    ));
    expect(tester.takeException(), isNull, reason: 'first frame');
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await _settle(tester);
    expect(find.text(AppStrings.errorFetchingMovieDetail), findsOneWidget);
    expect(find.text(AppStrings.logInAgain), findsNothing);

    online = true;
    await tester.tap(find.text(AppStrings.retry));
    await _settle(tester);
    expect(find.text('Movie 1'), findsOneWidget);
  });

  testWidgets('DetailScreen never shows the previous movie', (tester) async {
    final provider = DetailProvider(apiService: fakeApi(okResponse));
    // Real async: the request cannot finish under the fake test clock alone.
    await tester.runAsync(() => provider.fetchAllDetails(1));

    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: provider,
      child: _app(const DetailScreen(movieId: 2)),
    ));
    expect(find.text('Movie 1'), findsNothing);

    await _settle(tester);
    expect(find.text('Movie 2'), findsOneWidget);
  });

  final screens = {
    'HomeScreen': (
      build: (Object? Function(String) handler) => ChangeNotifierProvider(
            create: (_) => HomeProvider(apiService: fakeApi(handler)),
            child: _app(const HomeScreen()),
          ),
      error: AppStrings.errorFetchingMovies,
      loaded: AppStrings.nowPlaying,
    ),
    'ProfileScreen': (
      build: (Object? Function(String) handler) =>
          _app(ProfileScreen(apiService: fakeApi(handler))),
      error: AppStrings.errorFetchingProfile,
      loaded: 'tester',
    ),
  };

  for (final MapEntry(key: name, value: screen) in screens.entries) {
    testWidgets('$name shows a retry on failure and recovers', (tester) async {
      var online = false;
      await tester
          .pumpWidget(screen.build((p) => online ? okResponse(p) : null));
      await _settle(tester);
      expect(find.text(screen.error), findsOneWidget);

      online = true;
      await tester.tap(find.text(AppStrings.retry));
      await _settle(tester);
      expect(find.text(screen.error), findsNothing);
      expect(find.text(screen.loaded), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('$name can go back to login', (tester) async {
      await tester.pumpWidget(screen.build((_) => null));
      await _settle(tester);

      await tester.tap(find.text(AppStrings.logInAgain));
      await _settle(tester);

      expect(find.text(_loginMarker), findsOneWidget);
      expect(tester.state<NavigatorState>(find.byType(Navigator)).canPop(),
          isFalse);
    });
  }
}
