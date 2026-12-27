import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/spinner.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/main.dart';
import 'package:sahayak_mobile/screens/login/login_constants.dart';
import 'package:sahayak_mobile/screens/login/login_map.dart';
import 'package:sahayak_mobile/screens/login/login_rules.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/live_events.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/email_rule.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_test.dart';

const _user = {
  'id': 'u1',
  'name': 'Test User',
  'email': 'user@example.com',
  'role': {'id': 'r1', 'name': 'Viewer'},
  'permissions': <String>[],
};

final _email = find.byType(TextField).first;
final _password = find.byType(TextField).last;
final _button = find.widgetWithText(AppButton, 'Log in');

String _textOf(WidgetTester tester, Finder field) =>
    tester.widget<TextField>(field).controller!.text;

void main() {
  late List<http.Request> logins;
  late Completer<http.Response> answer;

  /// The smallest supported phone, with larger text.
  Future<void> openLogin(WidgetTester tester) async {
    logins = [];
    answer = Completer();
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(360, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    api
      ..accessToken = null
      ..client = MockClient((request) async {
        if (request.url.path != '/api/auth/login') {
          return FakeServer.json(<String, dynamic>{});
        }
        logins.add(request);
        return answer.future;
      });
    await tester.pumpWidget(
      SahayakApp(preferences: await SharedPreferences.getInstance()),
    );
    await tester.pump();
    await tester.pump();
  }

  /// Not pumpAndSettle: the map never stops.
  Future<void> wait(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
  }

  Future<void> press(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await wait(tester); // the page may still scroll to the field
    await tester.tap(target);
    await wait(tester);
  }

  Future<void> fillAndSend(WidgetTester tester) async {
    await tester.enterText(_email, ' user@example.com ');
    await tester.enterText(_password, ' secret ');
    await wait(tester); // the page scrolls to the field
    await press(tester, _button);
  }

  test('email and password follow the rules of the website', () {
    expect(emailError('  '), 'Email is required.');
    expect(emailError(' User.Name+1@example.co.in '), null);
    for (final wrong in ['user', 'a@b', '.a@b.in', 'a..b@c.in', 'a b@c.in']) {
      expect(emailError(wrong), 'Enter a valid email address.', reason: wrong);
    }
    expect(
      emailError('${'a' * 191}@example.com'),
      'Email must be at most 191 characters.',
    );
    expect(passwordError(''), 'Password is required.');
    expect(passwordError(' '), null);
    expect(passwordError('a' * 201), isNotNull);
  });

  testWidgets('an empty form shows its errors and sends nothing', (
    tester,
  ) async {
    await openLogin(tester);
    await press(tester, _button);
    expect(find.text('Email is required.'), findsOneWidget);
    expect(find.text('Password is required.'), findsOneWidget);
    expect(logins, isEmpty);

    await tester.enterText(_email, 'user');
    await tester.pump();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    await tester.enterText(_email, 'user@example.com');
    await tester.pump();
    expect(find.text('Enter a valid email address.'), findsNothing);
  });

  testWidgets('a refused login clears only the password', (tester) async {
    await openLogin(tester);
    await press(tester, find.text('Remember me'));
    await fillAndSend(tester);

    expect(find.byType(Spinner), findsOneWidget);
    await press(tester, _button); // a second tap while busy
    expect(logins, hasLength(1));
    expect(jsonDecode(logins.single.body), {
      'email': 'user@example.com',
      'password': ' secret ',
      'rememberMe': true,
    });

    answer.complete(FakeServer.error(401, 'Email or password is incorrect.'));
    await wait(tester);
    expect(find.text('Email or password is incorrect.'), findsOneWidget);
    expect(find.byType(Spinner), findsNothing);
    expect(_textOf(tester, _password), '');
    expect(_textOf(tester, _email), ' user@example.com ');

    // The message stays until the next login is sent
    await press(tester, _button);
    expect(find.text('Email or password is incorrect.'), findsOneWidget);
    answer = Completer();
    await fillAndSend(tester);
    expect(find.text('Email or password is incorrect.'), findsNothing);
    expect(jsonDecode(logins.last.body)['rememberMe'], true);
    answer.complete(FakeServer.error(401, 'Email or password is incorrect.'));
    await wait(tester);
  });

  testWidgets('field errors of the server also go under the fields', (
    tester,
  ) async {
    await openLogin(tester);
    await fillAndSend(tester);
    answer.complete(
      FakeServer.error(
        400,
        'Please check the highlighted fields.',
        fields: {'email': 'Not a known address.'},
      ),
    );
    await wait(tester);
    expect(find.text('Please check the highlighted fields.'), findsOneWidget);
    expect(find.text('Not a known address.'), findsOneWidget);
  });

  testWidgets('an error of no visible field shows only the alert', (
    tester,
  ) async {
    await openLogin(tester);
    await fillAndSend(tester);
    answer.complete(
      FakeServer.error(400, 'Please check.', fields: {'rememberMe': 'Wrong.'}),
    );
    await wait(tester);
    expect(find.text('Please check.'), findsOneWidget); // no toast with it
    expect(tester.testTextInput.isVisible, false); // the keyboard stays closed
  });

  testWidgets('a lost connection is explained', (tester) async {
    await openLogin(tester);
    await fillAndSend(tester);
    answer.completeError(http.ClientException('offline'));
    await wait(tester);
    expect(find.text(kCannotReachServer), findsOneWidget);
  });

  testWidgets('a good login leaves the login page', (tester) async {
    await openLogin(tester);
    await fillAndSend(tester);
    answer.complete(
      FakeServer.json({'accessToken': 't', 'user': _user}, cookie: 'next'),
    );
    await wait(tester);
    expect(_button, findsNothing);
    expect(find.byTooltip('Toggle sidebar'), findsOneWidget);
    liveEvents.stop();
    await tester.pump(kStreamMaxBackoff * 2);
  });

  testWidgets('the password can be shown, and the theme is saved', (
    tester,
  ) async {
    await openLogin(tester);
    await press(tester, find.byTooltip('Show password'));
    expect(tester.widget<TextField>(_password).obscureText, false);
    await press(tester, find.byTooltip('Hide password'));
    expect(tester.widget<TextField>(_password).obscureText, true);

    await press(tester, find.byTooltip('Theme'));
    await press(tester, find.text('Dark'));
    expect(tester.element(_button).isDark, true);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString(kThemeKey), 'dark');
  });

  group('the map', () {
    Future<void> openMap(WidgetTester tester, {bool reduced = false}) async {
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: MaterialApp(
            theme: buildTheme(Brightness.light),
            home: const LoginMap(),
          ),
        ),
      );
      // The image is decoded outside the fake clock of the test
      await tester.runAsync(
        () => precacheImage(
          kLoginMapImage,
          tester.element(find.byType(LoginMap)),
        ),
      );
      await tester.pump();
    }

    double opacity(WidgetTester tester) => tester
        .widget<FadeTransition>(
          find.descendant(
            of: find.byType(LoginMap),
            matching: find.byType(FadeTransition),
          ),
        )
        .opacity
        .value;
    double zoom(WidgetTester tester) => tester
        .widget<ScaleTransition>(
          find.descendant(
            of: find.byType(LoginMap),
            matching: find.byType(ScaleTransition),
          ),
        )
        .scale
        .value;
    // Of the drift: where the corner of the image is without the zoom of the intro
    Offset shift(WidgetTester tester) {
      final transforms = tester.widgetList<Transform>(
        find.ancestor(of: find.byType(Image), matching: find.byType(Transform)),
      );
      final move = transforms.firstWhere(
        (t) => t.transform.getMaxScaleOnAxis() == 1 && t.alignment == null,
      );
      final v = move.transform.getTranslation();
      return Offset(v.x, v.y);
    }

    testWidgets('zooms out and drifts with the timing of the website', (
      tester,
    ) async {
      await openMap(tester);
      expect((opacity(tester), zoom(tester)), (0, 1.4));
      // Measured on the website: x -22.6, y -9.4 at the start
      expect(shift(tester).dx, closeTo(-22.6, 0.5));

      // Measured at 500 ms: scale 1.185, opacity 0.538
      await tester.pump(const Duration(milliseconds: 500));
      expect(zoom(tester), closeTo(1.185, 0.005));
      expect(opacity(tester), closeTo(0.538, 0.01));
      await tester.pump(const Duration(milliseconds: 1700));
      expect((opacity(tester), zoom(tester)), (1, 1));

      // 22 s after the start the first way ends, and the map turns back
      await tester.pump(const Duration(milliseconds: 19800));
      expect(shift(tester).dx, closeTo(-240, 0.1));
      await tester.pump(const Duration(seconds: 28));
      expect(shift(tester).dx, closeTo(0, 0.1));
    });

    testWidgets('stands still when animations are off', (tester) async {
      await openMap(tester, reduced: true);
      expect((opacity(tester), zoom(tester)), (1, 1));
      await tester.pump(const Duration(seconds: 10));
      expect(shift(tester), Offset.zero);
    });
  });
}
