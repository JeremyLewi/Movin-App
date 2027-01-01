import 'package:flutter_movie_app/providers/home_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_adapter.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(
      {'session_id': 's', 'account_id': '1'}));

  test('HomeProvider sets hasError on failure and clears it on retry',
      () async {
    var online = false;
    final provider =
        HomeProvider(apiService: fakeApi((p) => online ? okResponse(p) : null));

    await provider.fetchAllMoviesAndLists();
    expect(provider.hasError, isTrue);
    expect(provider.isLoading, isFalse);

    online = true;
    await provider.fetchAllMoviesAndLists();
    expect(provider.hasError, isFalse);
  });
}
