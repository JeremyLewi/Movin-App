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
