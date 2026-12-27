import 'package:go_router/go_router.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_dialog.dart';
import 'package:sahayak_mobile/components/app_menu.dart';
import 'package:sahayak_mobile/components/app_sheet.dart';
import 'package:sahayak_mobile/components/forms/app_field.dart';
import 'package:sahayak_mobile/components/forms/app_form.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/main.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/live_events.dart';
import 'package:sahayak_mobile/services/session.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_test.dart';

const _user = {
  'id': 'u1',
  'name': 'Test User With A Very Long Name Indeed',
  'email': 'user@example.com',
  'role': {'id': 'r1', 'name': 'Administrator'},
  'designation': null,
  'permissions': ['war-room:view', 'tasks:view', 'states:view', 'users:view'],
  'authenticatorSince': null,
};

const _frame = {
  'incidents': [
    {
      'id': 'i1',
      'code': 'AS-FLD-26-01',
      'name': 'TEST- A flood with a name that is too long for the header',
      'stateId': 's1',
      'stateName': 'Assam',
      'disasterTypeId': 'd1',
      'level': 3,
      'status': 'OPEN',
      'openedAt': '2026-06-20T10:00:00Z',
    },
  ],
  'badges': {'tasksOverdue': 3, 'meetingsLive': 0},
  'features': {'whatsapp': false, 'voice': false},
  'network': [
    {'name': 'SMS', 'status': 'DOWN'},
  ],
};

Future<http.Response> _answer(http.Request request) async =>
    switch (request.url.path) {
      '/api/auth/refresh' || '/api/auth/login' => FakeServer.json({
        'accessToken': 't',
        'user': _user,
      }, cookie: 'next'),
      '/api/console/frame' => FakeServer.json(_frame),
      _ => FakeServer.json({'ok': true}),
    };

/// The menu listens to Android's back button through the router, like in the app.
Widget _routedApp(Widget page) => MaterialApp.router(
  theme: buildTheme(Brightness.light),
  routerConfig: GoRouter(
    routes: [GoRoute(path: '/', builder: (_, _) => page)],
  ),
);

void main() {
  Future<void> openApp(
    WidgetTester tester, {
    String? cookie,
    MockClientHandler answer = _answer,
  }) async {
    // The smallest phone we support, with larger text
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(360, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    FlutterSecureStorage.setMockInitialValues({kRefreshCookieKey: ?cookie});
    SharedPreferences.setMockInitialValues({});
    api
      ..accessToken = null
      ..client = MockClient(answer);
    await tester.pumpWidget(
      SahayakApp(preferences: await SharedPreferences.getInstance()),
    );
    // Not pumpAndSettle: skeletons and spinners never settle
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// Ends the live stream's wait before its next try.
  Future<void> stopStream(WidgetTester tester) async {
    liveEvents.stop();
    await tester.pump(kStreamMaxBackoff * 2);
  }

  Future<void> tapAndWait(WidgetTester tester, Finder target) async {
    await tester.tap(target);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('without a saved login the login page opens', (tester) async {
    await openApp(tester);
    expect(find.text('Log in'), findsOneWidget);
  });

  /// Leaves the app and opens it again.
  Future<void> leaveAndReturn(WidgetTester tester) async {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('started offline, the app logs in when it is opened again', (
    tester,
  ) async {
    await openApp(
      tester,
      cookie: 'saved',
      answer: (_) async => throw http.ClientException('offline'),
    );
    expect(find.text('Log in'), findsOneWidget);

    api.client = MockClient(_answer);
    await leaveAndReturn(tester);
    expect(find.text('The live picture of the incident.'), findsOneWidget);
    await stopStream(tester);
  });

  testWidgets('a menu row is read apart from the title of its group', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await openApp(tester, cookie: 'saved');
    await tapAndWait(tester, find.byTooltip('Toggle sidebar'));
    expect(tester.getSemantics(find.text('Masters')).label, 'Masters');
    expect(
      tester.getSemantics(find.text('Administration')).label,
      'Administration',
    );
    semantics.dispose();
    await stopStream(tester);
  });

  testWidgets('the account button is read by its name, not the initials', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await openApp(tester, cookie: 'saved');
    final button = tester.getSemantics(find.byTooltip('Account menu'));
    expect((button.label, button.tooltip), ('', 'Account menu'));
    semantics.dispose();
    await stopStream(tester);
  });

  test('the map intro is due once per start and after each login', () async {
    FlutterSecureStorage.setMockInitialValues({});
    api.client = MockClient(
      (_) async => FakeServer.json({'accessToken': 't', 'user': _user}),
    );
    final session = Session();
    expect((session.takeMapIntro(), session.takeMapIntro()), (true, false));
    await session.login('user@example.com', 'secret', rememberMe: false);
    expect((session.takeMapIntro(), session.takeMapIntro()), (true, false));
    session.dispose();
    liveEvents.stop();
  });

  testWidgets('the menu shows only permitted pages, and logs out', (
    tester,
  ) async {
    await openApp(tester, cookie: 'saved');
    expect(find.text('The live picture of the incident.'), findsOneWidget);
    expect(find.textContaining('TEST- A flood'), findsOneWidget);

    await tapAndWait(tester, find.byTooltip('Toggle sidebar'));
    expect(find.text('Meetings'), findsNothing); // no meetings:view
    expect(find.text('3'), findsOneWidget); // overdue tasks

    await tapAndWait(tester, find.text('Masters'));
    expect(find.text('States'), findsNWidgets(2)); // tab and title
    expect(find.text('Users'), findsOneWidget);
    expect(find.text('Districts'), findsNothing);

    await tapAndWait(tester, find.byTooltip('Toggle sidebar'));
    await tapAndWait(tester, find.text('Log out'));
    await tapAndWait(tester, find.text('Log out').last);
    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('You have been logged out.'), findsOneWidget);
    await tester.pump(kToastDuration); // let the toast go

    // The next user starts on the War Room, not on the page of the last one
    await tester.enterText(find.byType(TextField).first, 'user@example.com');
    await tester.enterText(find.byType(TextField).last, 'secret');
    await tester.pump(const Duration(seconds: 1));
    await tester.ensureVisible(find.text('Log in'));
    await tester.pump();
    await tapAndWait(tester, find.text('Log in'));
    expect(find.text('The live picture of the incident.'), findsOneWidget);
    await stopStream(tester);
  });

  testWidgets('a session that ended leads back to the same page', (
    tester,
  ) async {
    await openApp(tester, cookie: 'saved');
    await tapAndWait(tester, find.byTooltip('Toggle sidebar'));
    await tapAndWait(tester, find.text('Masters'));
    api.onSession!(null);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Log in'), findsOneWidget);
    api.onSession!(_user);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('States'), findsNWidgets(2));
    await stopStream(tester);
  });

  testWidgets('the back button closes an open menu and nothing else', (
    tester,
  ) async {
    await openApp(tester, cookie: 'saved');
    await tapAndWait(tester, find.byTooltip('Toggle sidebar'));
    await tapAndWait(tester, find.text('Masters'));
    await tapAndWait(tester, find.byTooltip('Theme'));
    expect(find.text('Dark'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('Dark'), findsNothing);
    expect(find.text('States'), findsNWidgets(2)); // still on the page

    await tester.binding
        .handlePopRoute(); // now the page's own back works again
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('The live picture of the incident.'), findsOneWidget);
    await stopStream(tester);
  });

  testWidgets('a long menu opens and closes', (tester) async {
    await tester.pumpWidget(
      _routedApp(
        Scaffold(
          body: AppMenu(
            items: [
              // MenuAnchor's own animation of the items fails for 22 of them
              for (var i = 0; i < 22; i++)
                AppMenuItem('Item $i', onPressed: () {}),
            ],
            builder: (_, toggle) =>
                TextButton(onPressed: toggle, child: const Text('Open')),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Item 3'));
    await tester.pumpAndSettle();
    expect(find.text('Item 3'), findsNothing);
  });

  testWidgets('a long menu opens at the chosen item, the page stays', (
    tester,
  ) async {
    final page = ScrollController();
    addTearDown(page.dispose);
    await tester.pumpWidget(
      _routedApp(
        Scaffold(
          body: ListView(
            controller: page,
            children: [
              AppMenu(
                items: [
                  for (var i = 0; i < 40; i++)
                    AppMenuItem('Item $i', selected: i == 30, onPressed: () {}),
                ],
                builder: (_, toggle) =>
                    TextButton(onPressed: toggle, child: const Text('Open')),
              ),
              const SizedBox(height: 3000),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Item 30').hitTestable(), findsOneWidget);
    expect(find.text('Item 0').hitTestable(), findsNothing);
    expect(page.offset, 0);
  });

  testWidgets('the x of a tall dialog scrolls away with the text', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: const AppDialog(title: 'Tall', children: [SizedBox(height: 900)]),
      ),
    );
    final close = find.byTooltip('Close');
    expect(close.hitTestable(), findsOneWidget);
    await tester.drag(find.text('Tall'), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(close.hitTestable(), findsNothing);
  });

  testWidgets('a form shows errors, takes server errors, and asks to discard', (
    tester,
  ) async {
    final name = TextEditingController();
    final form = AppForm({
      'name': () => name.text.isEmpty ? 'Name is required.' : null,
    });
    late BuildContext page;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Builder(
          builder: (context) {
            page = context;
            return const SizedBox();
          },
        ),
      ),
    );
    showAppSheet<void>(
      page,
      (_) => FormSheet(
        title: 'Add state',
        form: form,
        saving: false,
        onSave: form.validate,
        children: [
          AppTextField(
            form: form,
            name: 'name',
            label: 'Name',
            controller: name,
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Name is required.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Assam');
    await tester.pumpAndSettle();
    expect(find.text('Name is required.'), findsNothing);

    form.showError(
      ApiException(409, 'CONFLICT', 'Conflict', {'name': 'Already used.'}),
    );
    await tester.pumpAndSettle();
    expect(find.text('Already used.'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Add state'), findsNothing);
  });
}
