import 'package:flutter/material.dart';
import 'package:flutter_movie_app/core/constants/app_strings.dart';
import 'package:flutter_movie_app/main.dart';
import 'package:flutter_movie_app/providers/auth_provider.dart';
import 'package:flutter_movie_app/providers/detail_provider.dart';
import 'package:flutter_movie_app/providers/home_provider.dart';
import 'package:flutter_movie_app/ui/screens/login_screen.dart';
import 'package:flutter_movie_app/ui/screens/missing_token_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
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

  testWidgets('missing token screen shows how to provide it', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: MissingTokenScreen()));

    expect(find.text(AppStrings.missingTokenTitle), findsOneWidget);
    expect(find.text(AppStrings.missingTokenMessage), findsOneWidget);
    expect(AppStrings.missingTokenMessage,
        contains('--dart-define-from-file=env.json'));
  });
}
