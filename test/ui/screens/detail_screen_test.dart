import 'package:flutter/material.dart';
import 'package:flutter_movie_app/core/constants/app_strings.dart';
import 'package:flutter_movie_app/providers/detail_provider.dart';
import 'package:flutter_movie_app/ui/screens/detail_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_adapter.dart';
import '../../helpers/widget_helpers.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(
      {'session_id': 's', 'account_id': '1'}));

  testWidgets('DetailScreen shows a retry on failure and recovers',
      (tester) async {
    var online = false;
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => DetailProvider(
          apiService: fakeApi((p) => online ? okResponse(p) : null)),
      child: screenApp(const DetailScreen(movieId: 1)),
    ));
    expect(tester.takeException(), isNull, reason: 'first frame');
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await settle(tester);
    expect(find.text(AppStrings.errorFetchingMovieDetail), findsOneWidget);
    expect(find.text(AppStrings.logInAgain), findsNothing);

    online = true;
    await tester.tap(find.text(AppStrings.retry));
    await settle(tester);
    expect(find.text('Movie 1'), findsOneWidget);
  });

  testWidgets('DetailScreen never shows the previous movie', (tester) async {
    final provider = DetailProvider(apiService: fakeApi(okResponse));
    // Real async: the request cannot finish under the fake test clock alone.
    await tester.runAsync(() => provider.fetchAllDetails(1));

    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: provider,
      child: screenApp(const DetailScreen(movieId: 2)),
    ));
    expect(find.text('Movie 1'), findsNothing);

    await settle(tester);
    expect(find.text('Movie 2'), findsOneWidget);
  });
}
