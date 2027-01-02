import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_movie_app/core/constants/app_routes.dart';
import 'package:flutter_test/flutter_test.dart';

const loginMarker = 'login route';

/// [screen] with a stand-in for the login route.
Widget screenApp(Widget screen) => MaterialApp(
      home: screen,
      routes: {AppRoutes.login: (_) => const Text(loginMarker)},
    );

/// Lets the fake requests finish. pumpAndSettle would hang on spinners and on
/// the carousel timer.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Widget tests answer every real HTTP request with 400, so [NetworkImage]
/// always fails. Ignores only that error; call inside the test body.
void ignoreNetworkImageErrors() {
  final report = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exception is! NetworkImageLoadException) report?.call(details);
  };
  addTearDown(() => FlutterError.onError = report);
}

/// Stands in for url_launcher and returns the names of the methods called.
List<String> mockUrlLauncher(WidgetTester tester) {
  const channel = MethodChannel('plugins.flutter.io/url_launcher');
  final messenger = tester.binding.defaultBinaryMessenger;
  final calls = <String>[];
  messenger.setMockMethodCallHandler(channel, (call) async {
    calls.add(call.method);
    return true;
  });
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  return calls;
}

/// A surface tall enough to build the movie lists, with smaller text because
/// the much wider test font overflows the narrow movie cards.
void useTallSurface(WidgetTester tester) {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(800, 1400);
  tester.platformDispatcher.textScaleFactorTestValue = 0.5;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Lets the requests made by the movie cards finish, then removes the screen.
Future<void> removeScreen(WidgetTester tester) async {
  await settle(tester);
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}
