import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_movie_app/core/constants/app_routes.dart';
import 'package:flutter_movie_app/core/constants/app_strings.dart';
import 'package:flutter_movie_app/providers/auth_provider.dart';
import 'package:flutter_movie_app/ui/screens/login_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_adapter.dart';
import '../../helpers/widget_helpers.dart';

const _mainMarker = 'main route';
const _underMarker = 'screen below';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> logIn(
      WidgetTester tester, Object? Function(String) handler) async {
    mockUrlLauncher(tester);
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => AuthProvider(apiService: fakeApi(handler)),
      child: MaterialApp(
        home: const LoginScreen(),
        routes: {AppRoutes.main: (_) => const Text(_mainMarker)},
      ),
    ));

    await tester.tap(find.text(AppStrings.loginButton));
    // The session is requested a few seconds after the browser opens.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await settle(tester);
  }

  Object? loginOk(String path) => switch (path) {
        '/authentication/token/new' => {'request_token': 't'},
        '/authentication/session/new' => {'session_id': 's'},
        _ => {'id': 1},
      };

  NavigatorState navigator(WidgetTester tester) =>
      tester.state<NavigatorState>(find.byType(Navigator));

  /// Shows the login screen, on top of another screen if [pushed].
  Future<void> pumpLogin(WidgetTester tester,
      {FutureOr<Object?> Function(String)? handler,
      bool pushed = false}) async {
    mockUrlLauncher(tester);
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => AuthProvider(apiService: fakeApi(handler ?? loginOk)),
      child: MaterialApp(
        home: pushed ? const Text(_underMarker) : const LoginScreen(),
        routes: {
          AppRoutes.main: (_) => const Text(_mainMarker),
          AppRoutes.login: (_) => const LoginScreen(),
        },
      ),
    ));
    if (pushed) {
      navigator(tester).pushNamed(AppRoutes.login);
      await settle(tester);
    }
  }

  Future<void> submit(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await settle(tester);
  }

  testWidgets('continuing as a guest opens the main route', (tester) async {
    await pumpLogin(tester);

    await tester.tap(find.text(AppStrings.continueAsGuest));
    await settle(tester);

    expect(find.text(_mainMarker), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    expect(navigator(tester).canPop(), isFalse);
  });

  testWidgets('continuing as a guest removes a saved session', (tester) async {
    SharedPreferences.setMockInitialValues(
        {'session_id': 'old', 'account_id': '1'});
    await pumpLogin(tester);

    await tester.tap(find.text(AppStrings.continueAsGuest));
    await settle(tester);

    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
  });

  testWidgets('continuing as a guest goes back to the screen below',
      (tester) async {
    await pumpLogin(tester, pushed: true);

    await tester.tap(find.text(AppStrings.continueAsGuest));
    await settle(tester);

    expect(find.text(_underMarker), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.text(_mainMarker), findsNothing);
  });

  testWidgets('a successful login clears the screens below', (tester) async {
    await pumpLogin(tester, pushed: true);

    await tester.tap(find.text(AppStrings.loginButton));
    await submit(tester);

    expect(find.text(_mainMarker), findsOneWidget);
    expect(navigator(tester).canPop(), isFalse);
  });

  testWidgets('the guest button is hidden while logging in', (tester) async {
    await pumpLogin(tester);

    await tester.tap(find.text(AppStrings.loginButton));
    await tester.pump();

    expect(find.text(AppStrings.continueAsGuest), findsNothing);
    await submit(tester);
  });

  for (final succeeds in [true, false]) {
    testWidgets(
        'leaving during a login that ${succeeds ? 'succeeds' : 'fails'} '
        'does not throw', (tester) async {
      final token = Completer<void>();
      await pumpLogin(tester, pushed: true, handler: (path) async {
        if (path == '/authentication/token/new') {
          await token.future;
          if (!succeeds) return null;
        }
        return loginOk(path);
      });

      await tester.tap(find.text(AppStrings.loginButton));
      await tester.pump();
      navigator(tester).pop();
      await settle(tester);
      token.complete();
      await submit(tester);

      expect(tester.takeException(), isNull);
      expect(find.text(succeeds ? _mainMarker : _underMarker), findsOneWidget);
    });
  }

  testWidgets('a successful login opens the main route', (tester) async {
    await logIn(
        tester,
        (path) => switch (path) {
              '/authentication/token/new' => {'request_token': 't'},
              '/authentication/session/new' => {'session_id': 's'},
              _ => {'id': 1},
            });

    expect(find.text(_mainMarker), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
  });

  testWidgets('a failed login shows a snackbar and stays', (tester) async {
    await logIn(tester, (_) => null);

    expect(find.widgetWithText(SnackBar, AppStrings.authFailedMessage),
        findsOneWidget);
    expect(find.text(AppStrings.loginButton), findsOneWidget);
    expect(find.text(_mainMarker), findsNothing);
  });
}
