import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_movie_app/app.dart';
import 'package:flutter_movie_app/core/config/app_config.dart';
import 'package:flutter_movie_app/core/constants/app_routes.dart';
import 'package:flutter_movie_app/core/constants/app_strings.dart';
import 'package:flutter_movie_app/main.dart' as app;
import 'package:flutter_movie_app/providers/auth_provider.dart';
import 'package:flutter_movie_app/providers/detail_provider.dart';
import 'package:flutter_movie_app/providers/home_provider.dart';
import 'package:flutter_movie_app/ui/screens/login_screen.dart';
import 'package:flutter_movie_app/ui/screens/main_screen.dart';
import 'package:flutter_movie_app/ui/screens/missing_token_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _saved = {'session_id': 's', 'account_id': '1'};

/// Lets the requests of the real providers finish, then removes the app.
Future<void> _dispose(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  // Run with and without --dart-define=TMDB_TOKEN=dummy to cover both paths.
  for (final (name, prefs, screen) in [
    ('a saved session', _saved, MainScreen),
    ('no session', <String, Object>{}, LoginScreen),
    ('a session without account id', {'session_id': 's'}, LoginScreen),
  ]) {
    testWidgets('main() with $name', (tester) async {
      SharedPreferences.setMockInitialValues(prefs);

      await app.main();
      await tester.pump();

      expect(find.byType(AppConfig.hasToken ? screen : MissingTokenScreen),
          findsOneWidget);
      await _dispose(tester);
    });
  }

  testWidgets('MyApp opens the login screen', (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => HomeProvider()),
          ChangeNotifierProvider(create: (_) => DetailProvider()),
        ],
        child: const MyApp(),
      ),
    );

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text(AppStrings.loginButton), findsOneWidget);
  });

  testWidgets('MyApp opens the main screen on its route', (tester) async {
    SharedPreferences.setMockInitialValues(_saved);
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => HomeProvider()),
        ChangeNotifierProvider(create: (_) => DetailProvider()),
      ],
      child: const MyApp(initialRoute: AppRoutes.main),
    ));
    await tester.pump();

    expect(find.byType(MainScreen), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    await _dispose(tester);
  });

  test('release builds have the INTERNET permission', () {
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android.permission.INTERNET'));
  });
}
