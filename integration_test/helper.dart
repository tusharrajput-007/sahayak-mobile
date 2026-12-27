import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/main.dart' as app;

// Copied onto the emulator before the run (see README): line 1 the email, line 2 the password.
const kLoginFile = '/data/data/com.velsof.sahayak_mobile/files/test-login';

// What a test may do on the server only when asked for, e.g. --dart-define=CREATE=true
const kCreates = bool.fromEnvironment(
  'CREATE',
); // makes or changes TEST- records
const kPaidAi = bool.fromEnvironment(
  'PAID_AI',
); // plays a meeting that the paid AI follows

/// These tests log in, and some save: never on the real site.
void requireTestServer() {
  final host = Uri.parse(kApiBaseUrl).host;
  if (!host.contains('.internal.')) fail('$host is not a test server');
}

/// Starts the app and logs in when no saved login is left from the last run.
Future<void> startLoggedIn(WidgetTester tester) async {
  requireTestServer();
  await app.main();
  await waitFor(tester, _loginOrShell);

  final file = File(kLoginFile);
  if (find.byTooltip('Toggle sidebar').evaluate().isEmpty) {
    final [email, password, ...] = file.readAsLinesSync();
    // Not enterText: a failure there would print the text
    final fields = tester.widgetList<TextField>(find.byType(TextField));
    fields.first.controller!.text = email.trim();
    fields.last.controller!.text = password.trim();
    await tester.pump();
    await tester.tap(find.widgetWithText(AppButton, 'Log in'));
    await waitFor(tester, find.byTooltip('Toggle sidebar'));
  }
  if (file.existsSync()) file.deleteSync();
}

final _loginOrShell = find.byWidgetPredicate(
  (widget) =>
      widget is AppButton && widget.label == 'Log in' ||
      widget is AppIconButton && widget.label == 'Toggle sidebar',
);

/// Pumps until [target] is on screen. pumpAndSettle would wait forever: the login map,
/// skeletons and spinners never stop.
Future<void> waitFor(
  WidgetTester tester,
  Finder target, {
  Duration timeout = const Duration(seconds: 30),
}) async {
  final end = DateTime.now().add(timeout);
  while (target.evaluate().isEmpty) {
    if (DateTime.now().isAfter(end)) fail('Not on screen: $target');
    await tester.pump(const Duration(milliseconds: 100));
  }
  await settle(tester);
}

/// Lets sheets, menus and dialogs finish their animation.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> tapAndSettle(WidgetTester tester, Finder target) async {
  await tester.tap(target);
  await settle(tester);
}

Future<void> setTheme(WidgetTester tester, String name) async {
  await tapAndSettle(tester, find.byTooltip('Theme'));
  await tapAndSettle(tester, find.text(name));
}

bool _canCapture = false;

/// Saves screenshots/[name].png on the computer, e.g. name "tasks/board-dark".
Future<void> screenshot(WidgetTester tester, String name) async {
  final binding = IntegrationTestWidgetsFlutterBinding.instance;
  if (!_canCapture) {
    await binding.convertFlutterSurfaceToImage(); // allowed only once per run
    _canCapture = true;
  }
  await tester.pump();
  await binding.takeScreenshot(name);
}
