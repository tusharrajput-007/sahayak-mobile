import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/forms/selects.dart';
import 'package:sahayak_mobile/components/dashed_box.dart';
import 'package:sahayak_mobile/screens/tasks/task_card_view.dart';
import 'package:sahayak_mobile/screens/tasks/tasks_constants.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/console.dart';
import 'package:sahayak_mobile/services/lookups.dart';

import 'helper.dart';

/// Sends only reads and the login to the server. Every change is answered here: the task as the
/// server has it, with the change laid over it. The board then shows that change too.
class _MockWrites extends http.BaseClient {
  final http.Client _server;

  _MockWrites(this._server);

  /// Path and body of the changes the app asked for.
  final writes = <(String, Map<String, dynamic>)>[];
  final _changes = <String, Map<String, dynamic>>{};

  /// The next change is refused with this status, message and field errors.
  (int, String, Map<String, String>)? refusal;

  /// Shown on every task.
  static const _file = {
    'id': 'f1',
    'originalName': 'TEST-plan.pdf',
    'sizeBytes': 4096,
    'mimeType': 'application/pdf',
  };

  // Set to see the other states of the board
  bool isSlow = false;
  bool isBroken = false;
  bool isEmpty = false;
  bool hasNoIncident = false;
  bool hasSlowLookups = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final path = request.url.path.substring('/api'.length);
    if (path.startsWith('/auth/')) return _server.send(request);
    if (request.method != 'GET') return _write(request, path);
    if (path == '/files/f1/download') return _answer(200, 'TEST- file');

    if (path == '/tasks') {
      if (isSlow) await Future.delayed(const Duration(seconds: 4));
      if (isBroken) return _error(500, 'Something went wrong.', const {});
    }
    if (hasSlowLookups && path.startsWith('/lookups/')) {
      await Future.delayed(const Duration(seconds: 3));
    }
    final isTask = path == '/tasks' || path.startsWith('/tasks/');
    if (!isTask && path != '/console/frame') return _server.send(request);
    final data = await _read(request, path);
    if (path == '/console/frame') {
      if (hasNoIncident) data['incidents'] = [];
    } else if (path == '/tasks') {
      data['tasks'] = isEmpty
          ? []
          : [for (final task in data['tasks']) _changed(task)];
    } else {
      _changed(data);
    }
    return _answer(200, {'data': data});
  }

  Future<Map<String, dynamic>> _read(http.BaseRequest like, String path) async {
    final response = await _server.get(
      like.method == 'GET' ? like.url : like.url.replace(path: '/api$path'),
      headers: {'Authorization': like.headers['Authorization']!},
    );
    return jsonDecode(utf8.decode(response.bodyBytes))['data'];
  }

  dynamic _changed(dynamic task) {
    task.addAll(_changes[task['id']] ?? const <String, dynamic>{});
    if (task['nextStatuses'] == null) return task;
    task['nextStatuses'] = kTaskMoves[task['status']];
    task['backStatuses'] = kTaskBackMoves[task['status']] ?? const [];
    task['files'] = [_file];
    return task;
  }

  Future<http.StreamedResponse> _write(
    http.BaseRequest request,
    String path,
  ) async {
    final bytes = await request.finalize().toBytes();
    final Map<String, dynamic> body = request is http.Request
        ? jsonDecode(bytes.isEmpty ? '{}' : utf8.decode(bytes))
        : {'file': true};
    writes.add((path, body));
    await Future.delayed(const Duration(milliseconds: 500));
    if (refusal case (final status, final message, final fields)) {
      refusal = null;
      return _error(status, message, fields);
    }
    if (path == '/files') return _answer(201, {'data': _file});
    // A created task: any of the board's, to open it afterwards
    final id = path == '/tasks' ? createdId! : path.split('/')[2];
    final change = _changes.putIfAbsent(id, () => {});
    if (body['status'] case final String status) {
      change['status'] = status;
      change['blockedReason'] = status == 'BLOCKED' ? body['reason'] : null;
      change['doneNote'] = status == 'DONE' ? body['note'] : null;
    }
    final task = _changed(await _read(request, '/tasks/$id'));
    if (body['text'] case final String text) {
      change['comments'] = task['comments'] = [
        ...task['comments'],
        {
          'id': 'c${writes.length}',
          'author': 'TEST- Author',
          'byOwner': writes.length.isEven,
          'text': text,
          'at': DateTime.now().toUtc().toIso8601String(),
        },
      ];
    }
    if (path.endsWith('/remind')) {
      task['remindedVia'] = 'IN_APP+EMAIL';
      task['notSent'] = 'SMS and WhatsApp not sent: test number';
    }
    return _answer(200, {'data': task});
  }

  String? createdId;

  http.StreamedResponse _error(int status, String message, Map fields) =>
      _answer(status, {
        'error': {'code': 'TEST', 'message': message, 'fields': fields},
      });

  http.StreamedResponse _answer(int status, Object body) =>
      http.StreamedResponse(
        Stream.value(utf8.encode(jsonEncode(body))),
        status,
        headers: {'content-type': 'application/json'},
      );
}

/// Run at the phone's size, and again at 360 dp with 1.3 text (`wm size`, `font_scale`):
/// the pictures of a narrow phone get their own names.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('tasks', timeout: const Timeout(Duration(minutes: 9)), (
    tester,
  ) async {
    final server = _MockWrites(api.client);
    api.client = server;
    await startLoggedIn(tester);
    final isNarrow =
        tester.view.physicalSize.width / tester.view.devicePixelRatio < 400;

    var theme = '';
    Future<void> shot(String name) =>
        screenshot(tester, 'tasks/${isNarrow ? 'narrow-' : ''}$name$theme');
    Future<void> tap(Finder target) => tapAndSettle(tester, target);
    Future<void> tapText(String text) => tap(find.text(text));
    Finder button(String label) => find.widgetWithText(AppButton, label);
    final page = find.byType(CustomScrollView);
    Future<void> scroll(double by) async {
      await tester.drag(page.first, Offset(0, by));
      await settle(tester);
    }

    Finder cards(String status) => find.byWidgetPredicate(
      (w) => w is TaskCardView && w.task.status == status,
    );
    Finder card(String id) =>
        find.byWidgetPredicate((w) => w is TaskCardView && w.task.id == id);
    String idOf(Finder card) => tester.widget<TaskCardView>(card).task.id;

    /// Scrolls the page until [target] is at [y] of the screen.
    Future<void> bringTo(Finder target, double y) async {
      for (var i = 0; i < 40 && target.evaluate().isEmpty; i++) {
        await scroll(-300);
      }
      final by = y - tester.getTopLeft(target.first).dy;
      // In small steps: a fast drag would fling
      final hand = await tester.startGesture(const Offset(4, 400));
      for (var i = 0; i < 20; i++) {
        await hand.moveBy(Offset(0, by / 20));
        await tester.pump(const Duration(milliseconds: 30));
      }
      await tester.pump(const Duration(milliseconds: 300));
      await hand.up();
      await settle(tester);
    }

    Future<void> top() async {
      for (var i = 0; i < 3; i++) {
        await scroll(3000);
      }
    }

    final sheet = find.byType(SingleChildScrollView);
    Future<void> scrollSheet(double by) async {
      await tester.drag(sheet.last, Offset(0, by));
      await settle(tester);
    }

    Future<void> openCard(Finder card) async {
      await bringTo(card, 300);
      await tap(card.first);
      await waitFor(tester, find.text('History'));
    }

    Future<TestGesture> lift(Finder card) async {
      final hand = await tester.startGesture(tester.getCenter(card));
      await tester.pump(kDragPress + const Duration(milliseconds: 50));
      await hand.moveBy(const Offset(0, 8));
      await tester.pump(const Duration(milliseconds: 300));
      return hand;
    }

    Future<void> setTheme(String name) async {
      await tap(find.byTooltip('Theme'));
      await tapText(name);
      theme = name == 'Dark' ? '-dark' : '';
    }

    Future<void> closeSheet() => tap(find.byTooltip('Close').last);

    await setTheme('Light');
    await tap(find.byTooltip('Toggle sidebar'));
    await tapText('Tasks');
    await waitFor(tester, find.byType(TaskCardView));

    // Look only: every view, light and dark
    for (final name in ['Light', 'Dark']) {
      await setTheme(name);
      await shot('board');
      await tapText('All');
      await shot('assigned-to');
      await tester.enterText(find.byType(TextField), 'zzz');
      await settle(tester);
      await shot('assigned-to-none');
      await tester.enterText(find.byType(TextField), '');
      await settle(tester);
      await tapText('Me');
      await shot('board-me');
      await tapText('Me');
      await tapText('All');
      await tapText('All districts');
      await shot('districts');
      await tester.tapAt(const Offset(4, 500));
      await settle(tester);
      await tapText('All sources');
      await shot('sources');
      await tapText('Manual');
      await settle(tester);
      expect(cards('BLOCKED'), findsNothing); // these are Chat and Meeting
      await tapText('Manual');
      await tapText('All sources');
      await waitFor(tester, cards('NEW'));

      await openCard(cards('NEW'));
      await shot('task-new');
      await closeSheet();
      await openCard(cards('ACKNOWLEDGED'));
      await shot('task');
      final earlier = find.textContaining(' earlier');
      await tester.ensureVisible(earlier);
      await settle(tester);
      await tap(earlier);
      await scrollSheet(-150);
      await shot('task-tracker');
      await scrollSheet(-900);
      await shot('task-history');
      await scrollSheet(3000);
      await tap(button('Blocked'));
      await shot('blocked-dialog');
      await tap(button('Cancel'));
      await tap(button('Reassign'));
      await shot('reassign-dialog');
      await tapText('Select a person');
      await shot('reassign-people');
      await tester.tapAt(const Offset(100, 60));
      await settle(tester);
      await tap(button('Cancel'));
      await closeSheet();

      await openCard(cards('BLOCKED'));
      await shot('task-blocked');
      await closeSheet();
      await bringTo(cards('DONE'), 200);
      await shot('board-done');
      await openCard(cards('DONE'));
      await shot('task-done');
      await tap(button('Move back to In progress'));
      await shot('back-dialog');
      await tap(button('Cancel'));
      await closeSheet();

      await top();
      await tap(button('New task'));
      await shot('new');
      await scrollSheet(-900);
      await shot('new-below');
      await tap(button('Create task'));
      await shot('new-errors');
      expect(find.text('Title must be at least 3 characters.'), findsOne);
      await closeSheet(); // nothing typed: no question
      expect(button('Create task'), findsNothing);
    }

    await setTheme('Light');

    // A drag forward, cancelled
    await bringTo(cards('NEW'), 260);
    final moving = idOf(cards('NEW').first);
    var hand = await lift(card(moving));
    await shot('drag-start');
    final target = tester.getCenter(cards('ACKNOWLEDGED').first);
    await hand.moveTo(target);
    await tester.pump(const Duration(milliseconds: 100));
    await shot('drag-over');
    await hand.up();
    await settle(tester);
    await shot('move-dialog');
    await tap(button('Cancel'));
    expect(cards('NEW'), findsOne);
    expect(server.writes, isEmpty);

    // A drop on its own column slides back
    hand = await lift(card(moving));
    await hand.moveBy(const Offset(40, 30));
    await tester.pump();
    await hand.up();
    await settle(tester);
    expect(find.byType(DashedBox), findsNothing);
    expect(find.textContaining('Move to'), findsNothing);

    // From here all changes are answered by the mock
    hand = await lift(card(moving));
    await hand.moveTo(tester.getCenter(cards('ACKNOWLEDGED').first));
    await tester.pump(const Duration(milliseconds: 100));
    await hand.up();
    await settle(tester);
    await tester.enterText(find.byType(TextField), ' TEST- comment ');
    server.refusal = (409, 'The task is already Acknowledged.', const {});
    await tap(button('Move to Acknowledged'));
    await waitFor(tester, find.text('The task is already Acknowledged.'));
    await shot('move-refused');
    await tap(button('Move to Acknowledged'));
    await waitFor(tester, find.textContaining('is now Acknowledged.'));
    await shot('moved');
    expect(server.writes.last.$2, {
      'status': 'ACKNOWLEDGED',
      'note': 'TEST- comment',
    });
    await waitFor(tester, find.text('No tasks')); // New, or In progress

    // Hold at the bottom edge: the page scrolls to the columns below
    await top();
    await bringTo(cards('ACKNOWLEDGED'), 260);
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    hand = await lift(cards('ACKNOWLEDGED').first);
    await hand.moveTo(Offset(screen.width / 2, screen.height - 50));
    final gap = find.byType(DashedBox);
    final blockedHeader = find.text('Blocked');
    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (blockedHeader.evaluate().isNotEmpty &&
          tester.getCenter(blockedHeader.first).dy < screen.height * 0.75) {
        break;
      }
    }
    await hand.moveTo(tester.getCenter(blockedHeader.first));
    await tester.pump(const Duration(milliseconds: 200));
    await shot('drag-scrolled');
    debugPrint('gaps while over a lower column: ${gap.evaluate().length}');
    await hand.up();
    await settle(tester);
    await shot('drag-scrolled-drop');
    if (button('Cancel').evaluate().isNotEmpty) await tap(button('Cancel'));

    // The open card's buttons
    await top();
    await openCard(cards('ACKNOWLEDGED'));
    await tester.tap(button('In progress'));
    await tester.pump(const Duration(milliseconds: 200));
    await shot('task-busy');
    await waitFor(tester, find.textContaining('is now In progress.'));
    await shot('task-moved');
    expect(button('Move back to Acknowledged'), findsOne);
    await tap(button('Remind owner now'));
    await waitFor(tester, find.textContaining('was reminded by'));
    await shot('task-reminded');
    await tap(button('Move back to Acknowledged'));
    await tester.enterText(find.byType(TextField).last, 'ab');
    await settle(tester);
    expect(
      tester
          .widget<AppButton>(button('Move back to Acknowledged').last)
          .onPressed,
      isNull,
    );
    await tap(button('Cancel'));
    await tap(button('Blocked'));
    await tester.enterText(find.byType(TextField).last, 'TEST- no boats');
    await settle(tester);
    await shot('blocked-typed');
    await tap(button('Move to Blocked'));
    await waitFor(tester, find.text('Blocked: TEST- no boats'));
    await waitFor(tester, button('Unblock · in progress'));
    await shot('task-now-blocked');
    expect(server.writes.last.$2, {
      'status': 'BLOCKED',
      'reason': 'TEST- no boats',
    });

    /// Picks the first choice of the list that [field] opens.
    Future<void> pickFirst(String placeholder, String shotName) async {
      final field = find.widgetWithText(SearchableSelect, placeholder).last;
      await tester.ensureVisible(field);
      await settle(tester);
      await tap(field);
      if (find.text('No matches.').evaluate().isNotEmpty) {
        await shot('$shotName-loading');
      }
      final rows = find.descendant(
        of: find.byType(ListView),
        matching: find.byType(InkWell),
      );
      await waitFor(tester, rows); // the open list fills by itself
      await shot(shotName);
      await tap(rows.first);
    }

    // On a slow network the list is opened before its choices are there
    clearLookups();
    server.hasSlowLookups = true;
    await tap(button('Reassign'));
    await pickFirst('Select a person', 'reassign-choices');
    server.hasSlowLookups = false;
    await shot('reassign-picked');
    await tap(button('Reassign').last);
    await waitFor(tester, find.textContaining('The reminder ladder starts'));
    expect(server.writes.last.$2['reason'], isNull);

    await tester.ensureVisible(button('Add comment'));
    await settle(tester);
    await tester.enterText(
      find.byType(TextField).last,
      'TEST- a comment long enough to need a second line on a phone',
    );
    await settle(tester);
    await tester.ensureVisible(button('Add comment'));
    await settle(tester);
    await tap(button('Add comment'));
    await waitFor(
      tester,
      find.textContaining('TEST- Author', findRichText: true),
    );
    await shot('comment-added');
    await scrollSheet(3000);

    // The phone's own file windows are outside the app: a helper script taps there with adb
    if (!isNarrow) {
      await tap(button('Attach file'));
      await waitFor(tester, find.text('File attached.'));
      await shot('file-attached');
      await tester.ensureVisible(find.byTooltip('Download TEST-plan.pdf'));
      await settle(tester);
      await tap(find.byTooltip('Download TEST-plan.pdf'));
      await waitFor(tester, find.textContaining('Downloaded '));
      await shot('file-downloaded');
    }
    await closeSheet();

    // New task: the server refuses it, then takes it and the task opens
    await top();
    server.createdId = moving;
    if (!isNarrow) {
      // A file that was removed again leaves nothing to discard
      await tap(button('New task'));
      await tester.ensureVisible(find.text('Choose files'));
      await settle(tester);
      await tap(find.text('Choose files'));
      await waitFor(tester, find.text('4 KB'));
      await tester.ensureVisible(find.byTooltip('Remove TEST-plan.pdf'));
      await settle(tester);
      await tap(find.byTooltip('Remove TEST-plan.pdf'));
      await closeSheet();
      expect(button('Create task'), findsNothing);
    }
    await tap(button('New task'));
    await tester.enterText(find.byType(TextField).first, 'TEST- Send boats');
    await settle(tester);
    await settle(tester); // the keyboard makes the form smaller
    await pickFirst('Select a department', 'new-departments');
    await pickFirst('Select a district', 'new-districts');
    await pickFirst('Select a person', 'new-people');
    await shot('new-filled');
    await tap(find.byTooltip('Close').last);
    await shot('discard');
    await tap(button('Cancel').last);
    if (!isNarrow) {
      await tester.ensureVisible(find.text('Choose files'));
      await settle(tester);
      await tap(find.text('Choose files'));
      await waitFor(tester, find.text('4 KB'));
      await tester.ensureVisible(find.text('4 KB'));
      await settle(tester);
      await shot('new-file');
    }
    const late = 'The deadline must be within 30 days.';
    server.refusal = (400, 'Please check the fields.', const {'dueAt': late});
    await tap(button('Create task'));
    await waitFor(tester, find.text(late));
    await shot('new-refused');
    await tap(button('Create task'));
    await waitFor(tester, find.text('History'));
    await shot('created');
    expect(find.textContaining(' created. '), findsOne);
    debugPrint('Mock writes: ${server.writes.map((w) => w.$1).toList()}');
    debugPrint('New task: ${server.writes.last.$2.keys.toList()}');
    await closeSheet();

    // The other states of the board
    await top();
    server.isSlow = true;
    await tapText('All sources');
    await tapText('Manual');
    await shot('loading');
    server.isSlow = false;
    await waitFor(tester, find.byType(TaskCardView));
    server.isBroken = true;
    await tapText('Manual');
    await tapText('All sources');
    await waitFor(tester, button('Try again'));
    await shot('error');
    server
      ..isBroken = false
      ..isEmpty = true;
    await tap(button('Try again'));
    await waitFor(tester, find.text('No tasks'));
    await shot('empty');
    await scroll(-900); // it is below the empty columns
    await waitFor(tester, find.text('No tasks yet'));
    await shot('empty-below');
    server.hasNoIncident = true;
    final console = tester.element(page.first).read<Console>();
    await console.refresh();
    await waitFor(tester, find.text('No active incident'));
    await shot('no-incident');
    server
      ..isEmpty = false
      ..hasNoIncident = false;
    await console.refresh();
    await waitFor(tester, find.byType(TaskCardView));
    await setTheme('System');
  });
}
