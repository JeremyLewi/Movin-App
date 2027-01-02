import 'package:flutter_movie_app/providers/auth_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_adapter.dart';
import '../helpers/widget_helpers.dart';

const _saved = {'session_id': 's', 'account_id': '1'};

void main() {
  test('a saved session needs both ids', () async {
    for (final (prefs, expected) in [
      (<String, Object>{}, false),
      (<String, Object>{'session_id': 's'}, false),
      (<String, Object>{'account_id': '1'}, false),
      (<String, Object>{..._saved}, true),
    ]) {
      SharedPreferences.setMockInitialValues(prefs);
      expect(await AuthProvider.hasSavedSession(), expected, reason: '$prefs');
    }
  });

  test('clearSavedSession removes both ids', () async {
    SharedPreferences.setMockInitialValues({..._saved});

    await AuthProvider().clearSavedSession();

    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
    expect(await AuthProvider.hasSavedSession(), isFalse);
  });

  testWidgets('login saves nothing when the account id cannot be fetched',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final calls = mockUrlLauncher(tester);
    final provider = AuthProvider(
        apiService: fakeApi((path) => switch (path) {
              '/authentication/token/new' => {'request_token': 't'},
              '/authentication/session/new' => {'session_id': 's'},
              _ => null,
            }));

    bool? result;
    provider.createRequestTokenAndAuthenticate().then((ok) => result = ok);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(seconds: 1));
    }

    expect(result, isFalse);
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
    expect(calls, contains('closeWebView'));
  });

  testWidgets('a successful login saves both ids and closes the web view',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final calls = mockUrlLauncher(tester);
    final adapter = FakeAdapter((path) => switch (path) {
          '/authentication/token/new' => {'request_token': 't'},
          '/authentication/session/new' => {'session_id': 's'},
          _ => {'id': 1},
        });
    final provider = AuthProvider(apiService: apiFor(adapter));

    bool? result;
    provider.createRequestTokenAndAuthenticate().then((ok) => result = ok);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(seconds: 1));
    }

    expect(result, isTrue);
    expect(provider.sessionId, 's');
    expect(provider.accountId, '1');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('session_id'), 's');
    expect(prefs.getString('account_id'), '1');
    expect(calls, contains('closeWebView'));

    final session = adapter.requests[1];
    expect(session.method, 'POST');
    expect(session.data, {'request_token': 't'});
    expect(adapter.requests[2].queryParameters, {'session_id': 's'});
  });
}
