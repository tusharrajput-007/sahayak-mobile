import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/spinner.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/main.dart' as app;
import 'package:sahayak_mobile/services/api.dart';

import 'helper.dart';

const _wrongPassword = 'Email or password is incorrect.';
const _checkFields = 'Please check the highlighted fields.';
const _loginFile = '/data/data/com.velsof.sahayak_mobile/files/test-login';

final _button = find.widgetWithText(AppButton, 'Log in');
final _email = find.byType(TextField).first;
final _password = find.byType(TextField).last;
final _menu = find.byTooltip('Toggle sidebar');

TextField _field(WidgetTester tester, Finder field) =>
    tester.widget<TextField>(field);

http.Response _error(
  int status,
  String message, [
  Map<String, String>? fields,
]) => http.Response(
  jsonEncode({
    'error': {'code': 'TEST', 'message': message, 'fields': ?fields},
  }),
  status,
  headers: {'content-type': 'application/json'},
);

Future<void> _chooseTheme(WidgetTester tester, String name) async {
  await tapAndSettle(tester, find.byTooltip('Theme'));
  await tapAndSettle(tester, find.text(name));
}

/// Waits for the keyboard first: it sends back the old text when it opens.
Future<void> _type(WidgetTester tester, Finder field, String text) async {
  await tester.ensureVisible(field);
  await tester.tap(field);
  await tester.pump(const Duration(seconds: 1));
  await tester.enterText(field, text);
  await settle(tester);
}

/// The keyboard moves the form, so wait until it is open before the tap.
Future<void> _submit(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 1));
  await tester.ensureVisible(_button);
  await tapAndSettle(tester, _button);
}

/// Real typing would print the text when it fails, so the fields are filled directly.
Future<void> _logIn(WidgetTester tester, List<String> login) async {
  _field(tester, _email).controller!.text = login[0].trim();
  _field(tester, _password).controller!.text = login[1].trim();
  await tester.pump();
  await tapAndSettle(tester, find.text('Remember me'));
  await tester.tap(_button);
  await waitFor(tester, _menu);
}

Future<void> _restart(WidgetTester tester) async {
  api.accessToken = null; // it is only in memory
  runApp(const SizedBox());
  await tester.pump();
  await app.main();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('login page', (tester) async {
    // Wrong logins would lock the account, so they never reach the server. "Offline" at the
    // start opens the login page and keeps a login that is saved on the phone.
    final realClient = api.client;
    final logins = <Map<String, dynamic>>[];
    var answer = Completer<http.Response>();
    api.client = MockClient((request) {
      if (!request.url.path.endsWith('/auth/login')) {
        throw http.ClientException('offline');
      }
      logins.add(jsonDecode(request.body));
      return answer.future;
    });

    await app.main();
    await waitFor(tester, _button);

    for (final theme in ['Light', 'Dark']) {
      final name = 'login/${theme.toLowerCase()}';
      await _chooseTheme(tester, theme);
      await screenshot(tester, '$name-start');
      await tapAndSettle(tester, find.byTooltip('Theme'));
      await screenshot(tester, '$name-theme-menu');
      await tapAndSettle(tester, find.text(theme));

      // An empty form: errors under both fields, the first one gets the focus, nothing is sent
      final sent = logins.length;
      await tapAndSettle(tester, _button);
      expect(find.text('Email is required.'), findsOneWidget);
      expect(find.text('Password is required.'), findsOneWidget);
      expect(logins, hasLength(sent));
      await tester.pump(const Duration(seconds: 1)); // the keyboard opens
      expect(FocusManager.instance.primaryFocus?.context, isNotNull);
      await screenshot(tester, '$name-invalid');

      await _type(tester, _email, 'someone@');
      await settle(tester);
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      await screenshot(tester, '$name-bad-email');

      await _type(tester, _email, 'someone@example.com');
      await _type(tester, _password, 'not-a-password');
      await settle(tester);
      expect(find.text('Password is required.'), findsNothing);
      expect(_field(tester, _password).obscureText, true);
      await tapAndSettle(tester, find.byTooltip('Show password'));
      expect(_field(tester, _password).obscureText, false);
      await screenshot(tester, '$name-password-shown');

      await tester.ensureVisible(find.text('Remember me'));
      await tapAndSettle(tester, find.text('Remember me'));
      await _submit(tester);
      expect(find.byType(Spinner), findsOneWidget);
      await tester.tap(_button, warnIfMissed: false); // a second tap while busy
      await tester.pump(const Duration(seconds: 1)); // the keyboard closes
      expect(logins, hasLength(sent + 1));
      expect(logins.last['rememberMe'], true);
      await screenshot(tester, '$name-busy');

      answer.complete(_error(401, _wrongPassword));
      await waitFor(tester, find.text(_wrongPassword));
      expect(_field(tester, _password).controller!.text, '');
      expect(_field(tester, _email).controller!.text, 'someone@example.com');
      await screenshot(tester, '$name-error');

      answer = Completer()
        ..complete(
          _error(400, _checkFields, {'email': 'Not a known address.'}),
        );
      await _type(tester, _password, 'not-a-password');
      await _submit(tester);
      await waitFor(tester, find.text('Not a known address.'));
      expect(find.text(_checkFields), findsOneWidget);
      await screenshot(tester, '$name-field-error');

      answer = Completer()
        ..future
            .ignore() // it fails before the app asks for it
        ..completeError(http.ClientException('offline'));
      await _type(tester, _email, 'someone@example.com');
      await _type(tester, _password, 'not-a-password');
      await _submit(tester);
      await waitFor(tester, find.text(kCannotReachServer));
      await screenshot(tester, '$name-offline');

      // Back to the state of a fresh page
      answer = Completer();
      await tapAndSettle(tester, find.text('Remember me'));
      await tapAndSettle(tester, find.byTooltip('Hide password'));
      FocusManager.instance.primaryFocus?.unfocus();
      await _restart(tester);
      await waitFor(tester, _button);
    }
    await _chooseTheme(tester, 'System');

    // The real server, with the right login only
    final file = File(_loginFile);
    final login = file.readAsLinesSync();
    api.client = realClient;
    await _logIn(tester, login);
    await screenshot(tester, 'login/after-login');

    await tapAndSettle(tester, _menu);
    await tapAndSettle(tester, find.text('Masters'));
    await tapAndSettle(tester, find.byTooltip('Account menu'));
    await tapAndSettle(tester, find.text('Log out'));
    await tester.tap(find.widgetWithText(AppButton, 'Log out'));
    await waitFor(tester, _button);
    await screenshot(tester, 'login/after-logout');

    await _logIn(tester, login);
    // Not Masters: a chosen logout forgets the page
    expect(find.text('The live picture of the incident.'), findsOneWidget);
    await screenshot(tester, 'login/after-second-login');
    file.deleteSync();

    // "Remember me" survives a new start of the app
    await _restart(tester);
    await waitFor(tester, _menu);
    expect(_button, findsNothing);
  });
}
