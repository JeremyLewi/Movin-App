import 'package:flutter/material.dart';
import 'package:flutter_movie_app/core/constants/app_strings.dart';
import 'package:flutter_movie_app/ui/screens/missing_token_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('missing token screen shows how to provide it', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: MissingTokenScreen()));

    expect(find.text(AppStrings.missingTokenTitle), findsOneWidget);
    expect(find.text(AppStrings.missingTokenMessage), findsOneWidget);
    expect(AppStrings.missingTokenMessage,
        contains('--dart-define-from-file=env.json'));
  });
}
