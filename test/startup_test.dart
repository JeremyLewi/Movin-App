import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_movie_app/config/app_config.dart';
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

import 'fake_adapter.dart';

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
  test('a saved session needs both ids', () async {
    for (final (prefs, expected) in [
      (<String, Object>{}, false),
      (<String, Object>{'session_id': 's'}, false),
      (<String, Object>{'account_id': '1'}, false),
      (<String, Object>{..._saved}, true),
    ]) {
      SharedPreferences.setMockInitialValues(prefs);
      expect(await AuthProvider.hasSavedSession(), expected, reason: '$prefs');
    }
  });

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

  testWidgets('MyApp opens the main screen on its route', (tester) async {
    SharedPreferences.setMockInitialValues(_saved);
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => HomeProvider()),
        ChangeNotifierProvider(create: (_) => DetailProvider()),
      ],
      child: const app.MyApp(initialRoute: AppStrings.mainScreenRoute),
    ));
    await tester.pump();

    expect(find.byType(MainScreen), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    await _dispose(tester);
  });

  testWidgets('login saves nothing when the account id cannot be fetched',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (call) async {
      calls.add(call.method);
      return true;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    final provider = AuthProvider(
        apiService: fakeApi((path) => switch (path) {
              '/authentication/token/new' => {'request_token': 't'},
              '/authentication/session/new' => {'session_id': 's'},
              _ => null,
            }));

    bool? result;
    provider.createRequestTokenAndAuthenticate().then((ok) => result = ok);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(seconds: 1));
    }

    expect(result, isFalse);
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
    expect(calls, contains('closeWebView'));
  });

  test('release builds have the INTERNET permission', () {
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android.permission.INTERNET'));
  });
}
