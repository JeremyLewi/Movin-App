import 'package:flutter/material.dart';
import 'package:flutter_movie_app/core/constants/app_strings.dart';
import 'package:flutter_movie_app/ui/screens/profile_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_adapter.dart';
import '../../helpers/widget_helpers.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(
      {'session_id': 's', 'account_id': '1'}));

  Widget build(Object? Function(String) handler) =>
      screenApp(ProfileScreen(apiService: fakeApi(handler)));

  testWidgets('ProfileScreen shows a retry on failure and recovers',
      (tester) async {
    var online = false;
    await tester.pumpWidget(build((p) => online ? okResponse(p) : null));
    await settle(tester);
    expect(find.text(AppStrings.errorFetchingProfile), findsOneWidget);

    online = true;
    await tester.tap(find.text(AppStrings.retry));
    await settle(tester);
    expect(find.text(AppStrings.errorFetchingProfile), findsNothing);
    expect(find.text('tester'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('ProfileScreen can go back to login', (tester) async {
    await tester.pumpWidget(build((_) => null));
    await settle(tester);

    await tester.tap(find.text(AppStrings.logInAgain));
    await settle(tester);

    expect(find.text(loginMarker), findsOneWidget);
    expect(
        tester.state<NavigatorState>(find.byType(Navigator)).canPop(), isFalse);
  });
}
