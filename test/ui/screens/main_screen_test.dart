import 'package:flutter/material.dart';
import 'package:flutter_movie_app/core/constants/app_strings.dart';
import 'package:flutter_movie_app/providers/home_provider.dart';
import 'package:flutter_movie_app/ui/screens/main_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_adapter.dart';
import '../../helpers/widget_helpers.dart';

void main() {
  testWidgets('the tabs are labelled in English', (tester) async {
    // A guest, so that the profile tab sends nothing.
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => HomeProvider(apiService: fakeApi(okResponse)),
      child: screenApp(const MainScreen()),
    ));
    await settle(tester);

    final bar = find.byType(BottomNavigationBar);
    for (final label in [AppStrings.homeTab, AppStrings.profileTitle]) {
      expect(
          find.descendant(of: bar, matching: find.text(label)), findsOneWidget);
    }
    expect(AppStrings.homeTab, 'Home');
    await tester.pumpWidget(const SizedBox());
  });
}
