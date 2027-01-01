import 'package:flutter/material.dart';
import 'package:flutter_movie_app/core/constants/app_strings.dart';
import 'package:flutter_test/flutter_test.dart';

const loginMarker = 'login route';

/// [screen] with a stand-in for the login route.
Widget screenApp(Widget screen) => MaterialApp(
      home: screen,
      routes: {AppStrings.loginRoute: (_) => const Text(loginMarker)},
    );

/// Lets the fake requests finish. pumpAndSettle would hang on spinners and on
/// the carousel timer.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
