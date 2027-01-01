import 'package:flutter/services.dart';
import 'package:flutter_movie_app/providers/auth_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_adapter.dart';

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

  testWidgets('login saves nothing when the account id cannot be fetched',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (call) async {
      calls.add(call.method);
      return true;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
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
}
