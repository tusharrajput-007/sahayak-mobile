import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_sheet.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/components/dashed_box.dart';
import 'package:sahayak_mobile/screens/tasks/task_card_view.dart';
import 'package:sahayak_mobile/screens/tasks/task_sheets.dart';
import 'package:sahayak_mobile/screens/tasks/tasks_constants.dart';
import 'package:sahayak_mobile/screens/tasks/tasks_screen.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/console.dart';
import 'package:sahayak_mobile/services/live_events.dart';
import 'package:sahayak_mobile/services/lookups.dart';
import 'package:sahayak_mobile/services/session.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_test.dart';
import 'routed_app.dart';
import 'tasks_fixtures.dart';

/// Keeps a few tasks and changes them like the real server.
class _TaskServer {
  final tasks = [
    taskJson(id: 'k1', dueAt: _inHours(-1)),
    taskJson(id: 'k2', status: 'ACKNOWLEDGED', dueAt: _inHours(-2)),
    taskJson(id: 'k3', status: 'ACKNOWLEDGED', dueAt: _inHours(5), owner: 'u1'),
    taskJson(id: 'k4', status: 'BLOCKED', dueAt: _inHours(5)),
    taskJson(
      id: 'k5',
      status: 'DONE',
      dueAt: _inHours(-5),
      doneAt: _inHours(-6),
    ),
  ];

  /// Path and body of all changes.
  final writes = <(String, String)>[];
  final boardQueries = <Map<String, String>>[];
  http.Response? refusal;

  /// Lookups that fail once, by type.
  final brokenLookups = <String>{};
  Duration lookupDelay = Duration.zero;
  int districtCount = 1;

  static DateTime _inHours(int hours) =>
      DateTime.now().toUtc().add(Duration(hours: hours, minutes: 1));

  Map<String, dynamic> _detail(String id) => taskDetailJson(
    tasks.firstWhere((task) => task['id'] == id),
    next: const ['ACKNOWLEDGED', 'BLOCKED'],
    back: const ['IN_PROGRESS'],
  );

  Future<http.Response> answer(http.Request request) async {
    final path = request.url.path.substring('/api'.length);
    if (request.method == 'POST' && !path.startsWith('/auth')) {
      writes.add((path, request.body));
      if (refusal != null) return refusal!;
    }
    final parts = path.split('/');
    if (parts case ['', 'lookups', final type]) {
      await Future.delayed(lookupDelay);
      if (brokenLookups.remove(type)) return FakeServer.error(500, 'Broken.');
    }
    switch (parts) {
      case ['', 'auth', _]:
        return FakeServer.json({
          'accessToken': 't',
          'user': {
            'id': 'u1',
            'name': 'Test User',
            'email': 'user@example.com',
            'role': {'id': 'r1', 'name': 'Administrator'},
            'permissions': ['tasks:view', 'tasks:reopen'],
          },
        });
      case ['', 'console', 'frame']:
        return FakeServer.json({
          'incidents': [
            {
              'id': 'i1',
              'code': 'AS-FLD-26-01',
              'name': 'TEST- Flood',
              'stateId': 's1',
              'stateName': 'Assam',
              'disasterTypeId': 'x1',
              'level': 3,
              'status': 'OPEN',
            },
          ],
          'badges': {'tasksOverdue': 0, 'meetingsLive': 0},
          'features': {'whatsapp': false},
        });
      case ['', 'lookups', 'users']:
        return FakeServer.json([
          _person('o1', 'Other Department'),
          _person('o2', 'Test Department'),
        ]);
      case ['', 'lookups', final type]:
        return FakeServer.json([
          {
            'id': '$type-1',
            'label': 'Test ${type == 'districts' ? 'District' : 'Department'}',
          },
          if (type == 'districts')
            for (var i = 2; i <= districtCount; i++)
              {'id': 'districts-$i', 'label': 'District $i'},
        ]);
      case ['', 'tasks'] when request.method == 'GET':
        boardQueries.add(request.url.queryParameters);
        tasks.sort((a, b) => a['dueAt'].compareTo(b['dueAt']));
        return FakeServer.json({
          'incident': {
            'id': 'i1',
            'code': 'AS-FLD-26-01',
            'name': 'TEST- Flood',
            'stateId': 's1',
            'status': 'OPEN',
          },
          'tasks': tasks,
          'can': {'create': true, 'edit': true, 'remind': true},
        });
      case ['', 'tasks']:
        return FakeServer.json(_detail('k1'));
      case ['', 'tasks', final id, 'remind']:
        return FakeServer.json({
          ..._detail(id),
          'remindedVia': 'IN_APP+EMAIL',
          'notSent': 'SMS and WhatsApp not sent: test number',
        });
      case ['', 'tasks', final id, 'status' || 'move-back']:
        tasks.firstWhere((task) => task['id'] == id)['status'] = jsonDecode(
          writes.last.$2,
        )['status'];
        return FakeServer.json(_detail(id));
      case ['', 'tasks', final id, ...]:
        return FakeServer.json(_detail(id));
    }
    return FakeServer.json({});
  }

  Map<String, dynamic> _person(String id, String department) => {
    'id': id,
    'label': 'Person $id',
    'email': '$id@example.com',
    'mobile': '9000000005',
    'department': department,
    'district': 'Test District',
  };
}

void main() {
  late _TaskServer server;
  late BuildContext page;

  Future<void> wait(WidgetTester tester, [int milliseconds = 700]) async {
    for (var i = 0; i < 7; i++) {
      await tester.pump(Duration(milliseconds: milliseconds ~/ 7));
    }
  }

  Future<void> openPage(
    WidgetTester tester, {
    Widget screen = const TasksScreen(),
    Size size = const Size(360, 2400),
    double textScale = 1,
    void Function(_TaskServer server)? prepare,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    clearLookups();
    server = _TaskServer();
    prepare?.call(server);
    api.client = MockClient(server.answer);
    final session = Session();
    await session.login('user@example.com', 'secret', rememberMe: false);
    liveEvents.stop();
    final console = Console(session, await SharedPreferences.getInstance());
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: session),
          ChangeNotifierProvider.value(value: console),
        ],
        child: routedApp(
          Scaffold(
            body: Builder(
              builder: (context) {
                page = context;
                return screen;
              },
            ),
          ),
          builder: (_, child) => ToastHost(child: child!),
        ),
      ),
    );
    await wait(tester, 1400);
    addTearDown(() {
      console.dispose();
      session.dispose();
    });
  }

  /// Closes the page and lets toasts and the stream's wait end.
  Future<void> closePage(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(kStreamMaxBackoff * 2);
  }

  Finder card(String id) =>
      find.byWidgetPredicate((w) => w is TaskCardView && w.task.id == id);
  Finder button(String label) => find.widgetWithText(AppButton, label);

  Future<TestGesture> dragTo(
    WidgetTester tester,
    String id,
    Offset target,
  ) async {
    final gesture = await tester.startGesture(tester.getCenter(card(id)));
    await tester.pump(kDragPress + const Duration(milliseconds: 20));
    await gesture.moveTo(target);
    await tester.pump();
    return gesture;
  }

  testWidgets('shows the board on a small phone with large text', (
    tester,
  ) async {
    await openPage(tester, size: const Size(360, 3600), textScale: 1.5);
    expect(find.textContaining('5 tasks · 2 past deadline'), findsOneWidget);
    expect(find.text('AS-FLD-26-01 · TEST- Flood'), findsOneWidget);
    expect(find.text('Blocked: No boats left'), findsOneWidget);
    expect(find.text('Done on time'), findsOneWidget);
    expect(find.text('No tasks'), findsOneWidget); // In progress
    await closePage(tester);
  });

  testWidgets('filters: people here, the rest on the server', (tester) async {
    await openPage(tester);
    await tester.tap(find.text('All'));
    await wait(tester);
    await tester.tap(find.text('Me'));
    await wait(tester);
    expect(find.textContaining('1 task · 0 past deadline'), findsOneWidget);
    expect(find.text('None assigned here'), findsNWidgets(4));

    await tester.tap(find.text('All districts'));
    await wait(tester);
    await tester.tap(find.text('Test District').last);
    await wait(tester);
    expect(server.boardQueries.last, {
      'incidentId': 'i1',
      'districtId': 'districts-1',
    });
    await closePage(tester);
  });

  testWidgets('a card is dragged forward and lands by its deadline', (
    tester,
  ) async {
    await openPage(tester);
    final gesture = await dragTo(tester, 'k1', tester.getCenter(card('k3')));
    // Its old place and the gap, which is between the two cards
    final boxes = find.byType(DashedBox);
    expect(boxes, findsNWidgets(2));
    final gap = tester.getCenter(boxes.last).dy;
    expect(gap, greaterThan(tester.getCenter(card('k2')).dy));
    expect(gap, lessThan(tester.getCenter(card('k3')).dy));

    await gesture.up();
    await wait(tester);
    expect(find.text('Move to Acknowledged'), findsNWidgets(2));
    expect(server.writes, isEmpty);
    await tester.enterText(find.byType(TextField), ' Please hurry ');
    await tester.tap(button('Move to Acknowledged'));
    await wait(tester);
    expect(server.writes, [
      ('/tasks/k1/status', '{"status":"ACKNOWLEDGED","note":"Please hurry"}'),
    ]);
    expect(find.text('T-0001 is now Acknowledged.'), findsOneWidget);
    expect(find.byType(DashedBox), findsNothing);
    expect(
      tester.getCenter(card('k1')).dy,
      greaterThan(tester.getCenter(card('k2')).dy),
    );
    await closePage(tester);
  });

  testWidgets('a card slides back from a column it may not go to', (
    tester,
  ) async {
    await openPage(tester);
    final home = tester.getTopLeft(card('k1'));
    final gesture = await dragTo(tester, 'k1', tester.getCenter(card('k5')));
    expect(find.byType(DashedBox), findsOneWidget);
    await gesture.up();
    await tester.pump();
    await tester.pump(kCardReturn ~/ 2);
    expect(card('k1'), findsNWidgets(2)); // on its way
    await wait(tester);
    expect(card('k1'), findsOneWidget);
    expect(tester.getTopLeft(card('k1')), home);
    expect(find.textContaining('Move to'), findsNothing);
    await closePage(tester);
  });

  testWidgets('a move back needs a reason, and an error stays in the dialog', (
    tester,
  ) async {
    await openPage(tester);
    // The empty column "In progress"
    final gesture = await dragTo(
      tester,
      'k5',
      tester.getCenter(find.text('No tasks')),
    );
    await gesture.up();
    await wait(tester);
    final confirm = button('Move back to In progress');
    expect(tester.widget<AppButton>(confirm).onPressed, null);
    await tester.enterText(find.byType(TextField), 'By mistake');
    await tester.pump();

    server.refusal = FakeServer.error(409, 'The task is already Done.');
    await tester.tap(confirm);
    await wait(tester);
    expect(find.text('The task is already Done.'), findsOneWidget);
    server.refusal = null;
    await tester.tap(confirm);
    await wait(tester);
    expect(server.writes.last, (
      '/tasks/k5/move-back',
      '{"status":"IN_PROGRESS","reason":"By mistake"}',
    ));
    expect(confirm, findsNothing);
    await closePage(tester);
  });

  testWidgets('the page scrolls while a card is held near the edge', (
    tester,
  ) async {
    await openPage(tester, size: const Size(360, 640));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -350));
    await wait(tester);
    final before = tester.getTopLeft(find.text('Acknowledged')).dy;
    final gesture = await dragTo(tester, 'k1', const Offset(180, 630));
    await wait(tester, 280);
    expect(tester.getTopLeft(find.text('Acknowledged')).dy, lessThan(before));
    await gesture.up();
    await wait(tester);
    await closePage(tester);
  });

  testWidgets('side by side on a wide screen', (tester) async {
    await openPage(tester, size: const Size(915, 1200));
    final top = tester.getTopLeft(find.text('New')).dy;
    expect(tester.getTopLeft(find.text('Done')).dy, top);
    // Below the short column "Blocked"
    final gesture = await dragTo(
      tester,
      'k3',
      Offset(tester.getCenter(card('k4')).dx, 1100),
    );
    await gesture.up();
    await wait(tester);
    expect(button('Move to Blocked'), findsOneWidget);
    await closePage(tester);
  });

  testWidgets('a tablet: wide columns, a held card scrolls them sideways', (
    tester,
  ) async {
    await openPage(tester, size: const Size(800, 1280));
    // The page scrolls a step per frame
    Future<void> scrollOn() async {
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 30));
      }
    }

    final first = tester.getRect(card('k1'));
    expect(first.width, kColumnMinWidth - 2 * 8);
    expect(first.left, kPagePadding.left + 8); // in line with the page
    expect(find.text('Done').hitTestable(), findsNothing);

    // To "Done", where it may not go: it slides back to its place, now left of the screen
    final gesture = await dragTo(tester, 'k1', const Offset(780, 400));
    await scrollOn();
    expect(find.text('Done').hitTestable(), findsOneWidget);
    await gesture.up();
    await wait(tester);
    expect(server.writes, isEmpty);
    expect(tester.getTopLeft(card('k1')).dx, lessThan(0));

    // From "Acknowledged" to "Blocked", which was out of view at first
    await tester.drag(card('k5'), const Offset(600, 0));
    await wait(tester);
    final forward = await dragTo(tester, 'k3', const Offset(780, 400));
    await scrollOn();
    await forward.moveTo(tester.getCenter(card('k4')));
    await tester.pump();
    await forward.up();
    await wait(tester);
    expect(button('Move to Blocked'), findsOneWidget);
    // A wide dialog has its buttons in a row, the main one last
    final cancel = tester.getRect(button('Cancel'));
    final save = tester.getRect(button('Move to Blocked'));
    expect(cancel.top, save.top);
    expect(cancel.right, lessThan(save.left));
    await tester.tap(button('Cancel'));
    await wait(tester);
    await closePage(tester);
  });

  testWidgets('a cutout at the left: the page keeps clear, the panel fills', (
    tester,
  ) async {
    await openPage(tester, size: const Size(915, 1200));
    tester.view.padding = const FakeViewPadding(left: 40, right: 48);
    await wait(tester);
    expect(tester.getTopLeft(find.text('Tasks')).dx, 40 + kPagePadding.left);
    expect(
      tester.getTopRight(button('New task')).dx,
      915 - 48 - kPagePadding.right,
    );
    await tester.tap(button('New task'));
    await wait(tester);
    const panel = 915 - kFormSheetWidth + 1; // 1 = its border
    expect(tester.getTopLeft(find.byType(TextField).first).dx, panel + 24);
    // Short fields in pairs
    expect(
      tester.getTopLeft(find.text('Select a department')).dy,
      tester.getTopLeft(find.text('Select a district')).dy,
    );
    await closePage(tester);
  });

  testWidgets('the open task: status, reminder and comment', (tester) async {
    await openPage(tester, screen: const SizedBox(), textScale: 1.3);
    openTask(page, 'k1');
    await wait(tester, 1400);
    expect(find.text('1 earlier'), findsOneWidget);
    await tester.ensureVisible(find.text('1 earlier'));
    await tester.tap(find.text('1 earlier'));
    await wait(tester);
    expect(
      find.text('1. App notification and email to the owner'),
      findsOneWidget,
    );
    expect(find.textContaining('System · SAHAYAK app'), findsOneWidget);

    await tester.ensureVisible(button('Acknowledge'));
    await tester.tap(button('Acknowledge'));
    await wait(tester);
    expect(server.writes.last, (
      '/tasks/k1/status',
      '{"status":"ACKNOWLEDGED"}',
    ));

    await tester.tap(button('Remind owner now'));
    await wait(tester);
    expect(
      find.text(
        'Test Owner o1 was reminded by SAHAYAK Notifications + Email (SMS and WhatsApp not sent: test number).',
      ),
      findsOneWidget,
    );

    await wait(
      tester,
      kToastDuration.inMilliseconds,
    ); // toasts cover the button
    server.refusal = FakeServer.error(
      400,
      'Please check the highlighted fields.',
      fields: {'text': 'Write a comment.'},
    );
    await tester.enterText(find.byType(TextField), 'Any news?');
    await tester.pump();
    await tester.ensureVisible(button('Add comment'));
    await tester.tap(button('Add comment'));
    await wait(tester);
    expect(find.text('Write a comment.'), findsOneWidget);
    expect(find.text('Any news?'), findsOneWidget);
    server.refusal = null;
    await tester.tap(button('Add comment'));
    await wait(tester);
    expect(server.writes.last, ('/tasks/k1/comments', '{"text":"Any news?"}'));
    expect(find.text('Any news?'), findsNothing);
    await closePage(tester);
  });

  testWidgets('reassign leaves out the owner of now', (tester) async {
    await openPage(tester, screen: const SizedBox());
    openTask(page, 'k1');
    await wait(tester, 1400);
    await tester.tap(button('Reassign'));
    await wait(tester);
    await tester.tap(find.text('Select a person'));
    await wait(tester);
    expect(find.text('Person o1'), findsNothing);
    await tester.tap(find.text('Person o2'));
    await wait(tester);
    await tester.tap(button('Reassign').last);
    await wait(tester);
    expect(server.writes.last, (
      '/tasks/k1/reassign',
      '{"ownerUserId":"o2","reason":null}',
    ));
    await closePage(tester);
  });

  testWidgets('a new task: checks, order of people, and the server error', (
    tester,
  ) async {
    await openPage(tester, screen: const SizedBox(), textScale: 1.3);
    final console = page.read<Console>();
    final created = openNewTask(
      page,
      incident: console.incident!,
      districtId: 'districts-1',
      source: 'WAR_ROOM',
    );
    await wait(tester, 1400);
    await tester.tap(button('Create task'));
    await wait(tester);
    expect(find.text('Title must be at least 3 characters.'), findsOneWidget);
    expect(find.text('Department is required.'), findsOneWidget);
    expect(find.text('District is required.'), findsNothing); // preset

    await tester.enterText(find.byType(TextField).first, 'TEST- Send boats');
    await tester.tap(find.text('Select a department'));
    await wait(tester);
    await tester.tap(find.text('Test Department'));
    await wait(tester);
    await tester.tap(find.text('Select a person'));
    await wait(tester);
    expect(
      tester.getTopLeft(find.text('Person o2')).dy,
      lessThan(tester.getTopLeft(find.text('Person o1')).dy),
    );
    await tester.tap(find.text('Person o2'));
    await wait(tester);
    expect(find.text('o2@example.com · +91 90••• ••005'), findsOneWidget);

    server.refusal = FakeServer.error(
      400,
      'Please check the highlighted fields.',
      fields: {'dueAt': 'The deadline must be within 30 days.'},
    );
    await tester.tap(button('Create task'));
    await wait(tester);
    expect(find.text('The deadline must be within 30 days.'), findsOneWidget);

    server.refusal = null;
    await tester.tap(button('Create task'));
    await wait(tester);
    expect(server.writes.last.$1, '/tasks');
    final Map<String, dynamic> body = jsonDecode(server.writes.last.$2);
    expect(DateTime.parse(body['dueAt']).isAfter(DateTime.now()), true);
    expect(body..remove('dueAt'), {
      'incidentId': 'i1',
      'title': 'TEST- Send boats',
      'description': null,
      'departmentId': 'departments-1',
      'districtId': 'districts-1',
      'ownerUserId': 'o2',
      'source': 'WAR_ROOM',
      'fileIds': [],
    });
    expect(await created, 'k1');
    await closePage(tester);
  });

  testWidgets('a card slides back although its place is far away', (
    tester,
  ) async {
    await openPage(tester, size: const Size(360, 640));
    for (var i = 10; i < 30; i++) {
      server.tasks.add(taskJson(id: 'k$i', dueAt: _TaskServer._inHours(i)));
    }
    await wait(tester, kTaskPoll.inMilliseconds + 700);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -350));
    await wait(tester);
    final gesture = await dragTo(tester, 'k1', const Offset(180, 630));
    final built = find.byWidgetPredicate(
      (w) => w is TaskCardView && w.task.id == 'k1',
      skipOffstage: false,
    );
    for (var i = 0; i < 300 && built.evaluate().length > 1; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(built, findsOneWidget); // only the lifted one
    final lifted = tester.getTopLeft(card('k1')).dy;
    await gesture.moveTo(const Offset(180, 300));
    await tester.pump();
    await gesture.up();
    await tester.pump();
    await tester.pump(kCardReturn ~/ 2);
    expect(card('k1'), findsOneWidget);
    expect(tester.getTopLeft(card('k1')).dy, lessThan(lifted - 330));
    await wait(tester);
    expect(card('k1'), findsNothing);
    await closePage(tester);
  });

  testWidgets('a new card above does not change where a card slides back', (
    tester,
  ) async {
    await openPage(tester);
    final gesture = await dragTo(tester, 'k3', tester.getCenter(card('k5')));
    server.tasks.add(
      taskJson(
        id: 'k9',
        status: 'ACKNOWLEDGED',
        dueAt: _TaskServer._inHours(-9),
      ),
    );
    await wait(tester, kTaskPoll.inMilliseconds + 700);
    expect(card('k9'), findsOneWidget);
    final home = tester.getTopLeft(card('k3').first);
    await gesture.up();
    await tester.pump();
    await tester.pump(kCardReturn - const Duration(milliseconds: 1));
    // Not at the place of k2, which now has the old position of k3
    expect(
      (tester.getTopLeft(card('k3').last) - home).distance,
      lessThan(20), // it is still tilted
    );
    await wait(tester);
    await closePage(tester);
  });

  testWidgets('a second finger does not change the dragged card', (
    tester,
  ) async {
    await openPage(tester);
    final first = await tester.startGesture(tester.getCenter(card('k1')));
    await tester.pump(kDragPress ~/ 2);
    final second = await tester.startGesture(tester.getCenter(card('k3')));
    await tester.pump(kDragPress);
    expect(card('k1'), findsNWidgets(2));
    expect(card('k3'), findsOneWidget);
    await second.cancel(); // lifted, it would open its card
    await first.up();
    await wait(tester);
    // And the next finger may drag again
    final next = await dragTo(tester, 'k3', tester.getCenter(card('k5')));
    expect(card('k3'), findsNWidgets(2));
    await next.up();
    await wait(tester);
    await closePage(tester);
  });

  testWidgets('another link opens its task while the page is open', (
    tester,
  ) async {
    final link = ValueNotifier<String?>(null);
    await openPage(
      tester,
      screen: ValueListenableBuilder(
        valueListenable: link,
        builder: (_, taskId, _) => TasksScreen(linkedTaskId: taskId),
      ),
    );
    expect(find.text('History'), findsNothing);
    link.value = 'k2';
    await wait(tester, 1400);
    expect(find.text('History'), findsOneWidget);
    await closePage(tester);
  });

  testWidgets('a long menu stays below its box', (tester) async {
    await openPage(
      tester,
      size: const Size(360, 700),
      prepare: (server) => server.districtCount = 30,
    );
    final box = find.text('All districts');
    final bottom = tester.getBottomLeft(box).dy;
    await tester.tap(box);
    await wait(tester);
    expect(box, findsNWidgets(2));
    expect(tester.getTopLeft(box.last).dy, greaterThan(bottom));
    await closePage(tester);
  });

  testWidgets('the open list fills when its choices arrive, after a retry', (
    tester,
  ) async {
    await openPage(
      tester,
      screen: const SizedBox(),
      size: const Size(360, 700),
      prepare: (server) => server
        ..brokenLookups.add('users')
        ..lookupDelay = const Duration(seconds: 1),
    );
    openNewTask(page, incident: page.read<Console>().incident!);
    await wait(tester);
    await tester.enterText(find.byType(TextField).first, 'TEST- Send boats');
    await wait(tester);
    await tester.ensureVisible(find.text('Select a person'));
    await wait(tester);
    await tester.tap(find.text('Select a person'));
    await wait(tester);
    expect(find.text('No matches.'), findsOneWidget);
    await wait(tester, 3500);
    expect(find.text('No matches.'), findsNothing);
    await tester.tap(find.text('Person o1'));
    await wait(tester);
    // The title does not get the focus back
    expect(tester.testTextInput.isVisible, false);
    expect(find.text('o1@example.com · +91 90••• ••005'), findsOneWidget);
    await closePage(tester);
  });

  testWidgets('a form with its first values closes without a question', (
    tester,
  ) async {
    await openPage(tester, screen: const SizedBox());
    openNewTask(page, incident: page.read<Console>().incident!);
    await wait(tester);
    final title = find.byType(TextField).first;
    await tester.enterText(title, 'T');
    await wait(tester);
    await tester.tap(button('Cancel'));
    await wait(tester);
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(button('Cancel').last);
    await wait(tester);

    await tester.enterText(title, '');
    await wait(tester);
    await tester.tap(button('Cancel'));
    await wait(tester);
    expect(button('Create task'), findsNothing);
    await closePage(tester);
  });

  testWidgets('a phone on its side: narrower panel, form above the keyboard', (
    tester,
  ) async {
    await openPage(
      tester,
      screen: const SizedBox(),
      size: const Size(915, 412),
    );
    openNewTask(page, incident: page.read<Console>().incident!);
    await wait(tester);
    final title = find.byType(TextField).first;
    expect(
      tester.getTopLeft(find.byType(FormSheet)).dx,
      915 - kFormSheetWidth + 1, // its border
    );
    await tester.showKeyboard(title);
    tester.view.viewInsets = FakeViewPadding(
      bottom: 270 * tester.view.devicePixelRatio,
    );
    addTearDown(tester.view.resetViewInsets);
    await wait(tester);
    tester.testTextInput.enterText('TEST- Send boats'); // still has the focus
    await wait(tester);
    expect(find.text('TEST- Send boats').hitTestable(), findsOneWidget);
    expect(tester.getBottomLeft(title).dy, lessThan(412 - 270));
    await tester.ensureVisible(button('Create task'));
    await wait(tester);
    expect(button('Create task').hitTestable(), findsOneWidget);
    await closePage(tester);
  });
}
