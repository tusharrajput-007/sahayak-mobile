import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_dialog.dart';
import 'package:sahayak_mobile/components/app_menu.dart';
import 'package:sahayak_mobile/components/app_sheet.dart';
import 'package:sahayak_mobile/components/forms/app_text_input.dart';
import 'package:sahayak_mobile/components/forms/date_time_pickers.dart';
import 'package:sahayak_mobile/models/meeting.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/screens/meetings/live_transcript.dart';
import 'package:sahayak_mobile/screens/meetings/meeting_picker.dart';
import 'package:sahayak_mobile/screens/meetings/minutes_card.dart';
import 'package:sahayak_mobile/screens/meetings/suggestion_queue.dart';
import 'package:sahayak_mobile/screens/meetings/video_field.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/theme_controller.dart';

import 'helper.dart';
import 'meetings_steps.dart';

// The live meeting is played on the phone from a finished TEST- meeting: a simulated meeting
// on the server asks the paid AI. Real server: page, form, edit, people, cancel.

const _title = 'TEST- tester meeting';
// Makes and cancels two real meetings: only with --dart-define=CREATE=true
const _creates = bool.fromEnvironment('CREATE');
const _finished = 'TEST- app live meeting';

Map<String, dynamic> _copy(Object? json) => jsonDecode(jsonEncode(json));

Map<String, dynamic> _item(
  String id,
  String kind,
  String text, [
  Map<String, dynamic> more = const {},
]) => {
  'id': id,
  'kind': kind,
  'text': text,
  'owner': null,
  'ownerName': null,
  'district': null,
  'dueAt': null,
  'status': 'PROPOSED',
  'origin': 'AI',
  'sourceSeqs': [8],
  'rejectReason': null,
  'decidedBy': null,
  'decidedAt': null,
  'task': null,
  'conversionProblem': null,
  'pendingChange': null,
  ...more,
};

/// The real client, except that [room] (when set) is answered and changed on the phone.
class _Server extends http.BaseClient {
  final _real = api.client; // the app's own, with its connection settings
  final writes = <String>[];
  Map<String, dynamic>? room;
  Map<String, dynamic>? Function(String path, dynamic body)? onWrite;

  // Never on the server: these tell people, call the note-taker or the paid AI
  static final _forbidden = RegExp(
    r'/(start|simulate|note-taker|remind|send-mom|convert|end|assistant)$',
  );

  http.StreamedResponse _json(Object data, [int status = 200]) =>
      http.StreamedResponse(
        Stream.value(utf8.encode(jsonEncode(data))),
        status,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final path = request.url.path.replaceFirst('/api', '');
    final room = this.room;
    final isWrite = request.method != 'GET' && !path.startsWith('/auth/');
    if (isWrite) writes.add('${request.method} $path');
    if (room != null) {
      if (path == '/meetings/${room['meeting']['id']}/room') {
        return _json({'data': room});
      }
      // The edit form: as if the meeting had a link
      if (path == '/meetings/${room['meeting']['id']}' && !isWrite) {
        final answer = await http.Response.fromStream(
          await _real.send(request),
        );
        final detail = _copy(jsonDecode(utf8.decode(answer.bodyBytes)));
        (detail['data'] as Map<String, dynamic>).addAll({
          'videoProvider': 'GOOGLE_MEET',
          'videoLink': 'https://meet.google.com/abc-defg-hij',
        });
        return _json(detail);
      }
      if (path == '/meetings/board') {
        final answer = await http.Response.fromStream(
          await _real.send(request),
        );
        final board = _copy(jsonDecode(utf8.decode(answer.bodyBytes)));
        for (final row in board['data']['rows'] as List) {
          if (row['id'] != room['meeting']['id']) continue;
          for (final key in (row as Map<String, dynamic>).keys.toList()) {
            row[key] = room['meeting'][key];
          }
        }
        return _json(board);
      }
      if (isWrite) {
        final text = (request as http.Request).body;
        final body = text.isEmpty ? null : jsonDecode(text);
        await Future.delayed(const Duration(milliseconds: 300));
        final answer = onWrite?.call(path, body);
        return answer == null
            ? _json({
                'error': {'code': 'CONFLICT', 'message': 'Refused by the test'},
              }, 409)
            : _json({'data': answer});
      }
    }
    if (isWrite && _forbidden.hasMatch(path)) {
      throw StateError('Not allowed on the server: $path');
    }
    if (isWrite) debugPrint('WRITE ${request.method} $path');
    try {
      return await _real.send(request);
    } catch (e) {
      debugPrint('NETWORK ${request.method} $path: $e');
      rethrow;
    }
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final server = _Server();
  final problems = <String>[];
  var prefix = 'meetings/t-';

  Finder input(String label) =>
      find.byWidgetPredicate((w) => w is AppTextInput && w.label == label);
  Finder button(String label) => find.widgetWithText(AppButton, label);
  Finder inDialog(Finder target) =>
      find.descendant(of: find.byType(AppDialog), matching: target);
  Finder inSheet(Finder target) =>
      find.descendant(of: find.byType(AppSheet), matching: target);
  MeetingRoom room(WidgetTester tester) =>
      tester.widget<MinutesCard>(find.byType(MinutesCard)).query.data!;

  void theme(WidgetTester tester, ThemeMode mode) => tester
      .element(find.byType(Navigator).first)
      .read<ThemeController>()
      .choose(mode);

  Future<void> shoot(WidgetTester tester, String name) async {
    await screenshot(tester, '$prefix$name');
    theme(tester, ThemeMode.dark);
    await settle(tester);
    await screenshot(tester, '$prefix$name-dark');
    theme(tester, ThemeMode.light);
    await settle(tester);
  }

  void go(WidgetTester tester, String path) =>
      GoRouter.of(tester.element(find.byType(Scaffold).last)).go(path);

  Future<void> wait(WidgetTester tester, int seconds) async {
    for (var i = 0; i < seconds * 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  /// One failed part must not hide the others: the emulator is shared.
  Future<void> part(
    WidgetTester tester,
    String name,
    Future<void> Function() run,
  ) async {
    debugPrint('PART $name');
    try {
      await run();
    } catch (e, stack) {
      final where = '$stack'
          .split('\n')
          .where((line) => line.contains('meetings_'))
          .take(2)
          .join(' | ');
      problems.add('$name: ${'$e'.split('\n').take(4).join(' ')} at $where');
      debugPrint('PROBLEM ${problems.last}');
      await screenshot(tester, '${prefix}problem-${name.replaceAll(' ', '-')}');
      // Close whatever is open
      for (var i = 0; i < 3; i++) {
        final navigator = tester.state<NavigatorState>(
          find.byType(Navigator).first,
        );
        if (!navigator.canPop()) break;
        navigator.pop();
        await settle(tester);
      }
    }
    Object? error;
    while ((error = tester.takeException()) != null) {
      problems.add('$name: exception ${'$error'.split('\n').first}');
      debugPrint('PROBLEM ${problems.last}');
    }
  }

  testWidgets('meetings', (tester) async {
    api.client = server;
    await startLoggedIn(tester);
    await waitFor(tester, find.byTooltip('Account menu'));
    final isSmall =
        tester.view.physicalSize.width / tester.view.devicePixelRatio < 400;
    if (isSmall) prefix = 'meetings/t360-';
    theme(tester, ThemeMode.light);

    final List<dynamic> rows = (await api.get('/meetings/board'))['rows'];
    final finished = rows.firstWhere((row) => row['title'] == _finished)['id'];
    final real = _copy(await api.get('/meetings/$finished/room'));
    final lines = real['transcript'] as List;

    await part(tester, 'page', () async {
      await tapAndSettle(tester, find.byTooltip('Toggle sidebar'));
      await tapAndSettle(tester, find.text('Meetings'));
      await waitFor(tester, button('People'));
      await shoot(tester, 'page');
      await tapAndSettle(tester, find.byType(MeetingPicker));
      await shoot(tester, 'chooser');
      await tester.tapAt(const Offset(200, 80));
      await settle(tester);
      if (find.text('All meetings').evaluate().isNotEmpty) {
        await tapAndSettle(tester, find.text('All meetings'));
        await wait(tester, 3);
      }
      await tapAndSettle(tester, find.byType(MeetingPicker));
      expect(find.text(_finished), findsWidgets);
      await shoot(tester, 'chooser-all');
      await tapAt(tester, find.text(_finished).last);
      await waitFor(tester, find.textContaining('of 1 joined'));
      expect(room(tester).meeting.id, finished);
      // The last of the list: the chooser opens at it
      await scrollTo(tester, find.byType(MeetingPicker));
      await tapAndSettle(tester, find.byType(MeetingPicker));
      await tapAt(tester, find.byType(AppMenuItem).last);
      await wait(tester, 3);
      await scrollTo(tester, find.byType(MeetingPicker));
      await tapAndSettle(tester, find.byType(MeetingPicker));
      expect(find.byType(AppMenuItem).last.hitTestable(), findsOneWidget);
      await shoot(tester, 'chooser-chosen');
      await tester.tapAt(const Offset(200, 80));
      await settle(tester);
    });

    await part(tester, 'finished meeting', () async {
      go(tester, '$kMeetingsPath/$finished');
      await waitFor(tester, find.text('Note-taker left'));
      expect(button('End meeting'), findsNothing);
      expect(button('Edit'), findsNothing);
      await shoot(tester, 'finished-top');
      await scrollTo(tester, find.byType(LiveTranscript));
      await shoot(tester, 'finished-transcript');
      await scrollTo(tester, find.byType(MinutesCard));
      await shoot(tester, 'finished-minutes');
      await tapAt(tester, button('Change editor'));
      await wait(tester, 2);
      await shoot(tester, 'editor');
      await tapAndSettle(tester, inDialog(button('Cancel')));
      await tapAt(tester, button('Share minutes'));
      await shoot(tester, 'share');
      await tapAndSettle(tester, inDialog(button('Cancel')));
      expect(server.writes, isEmpty);
    });

    if (_creates && !isSmall) {
      final created = <String>[];
      addTearDown(() async {
        for (final id in created) {
          final now = MeetingRoom.fromJson(await api.get('/meetings/$id/room'));
          if (now.meeting.isScheduled) await api.post('/meetings/$id/cancel');
        }
      });
      for (final provider in ['Zoom', 'Google Meet']) {
        await part(tester, 'schedule $provider', () async {
          await schedule(tester, '$_title $provider', provider: provider);
          created.add(room(tester).meeting.id);
          expect(room(tester).videoLink, startsWith('https://'));
          expect(
            room(tester).videoProvider,
            provider == 'Zoom' ? 'ZOOM' : 'GOOGLE_MEET',
          );
          expect(button('Join ($provider)'), findsOneWidget);
          await wait(tester, 5);
          await scrollTo(tester, button('People'));
          await shoot(tester, 'scheduled-$provider');
        });
      }
      await part(tester, 'edit', () async {
        go(tester, '$kMeetingsPath/${created.first}');
        await waitFor(tester, find.text('$_title Zoom'));
        final before = room(tester);
        await tapAt(tester, button('Edit'));
        await waitFor(tester, find.byType(VideoField));
        await waitFor(tester, find.textContaining('Created automatically'));
        await shoot(tester, 'edit-top');
        await tester.enterText(input('Title / Agenda'), '$_title Zoom edited');
        await hideKeyboard(tester);
        await switchOff(tester, 'Email');
        await switchOff(tester, 'SMS');
        await shoot(tester, 'edit-bottom');
        final draft = draftOf(tester);
        final start = draft.startTime;
        final end = draft.endTime;
        final minutes = before.meeting.endAt.difference(before.meeting.startAt);
        // An hour later by the picker: the end must follow
        await tapAt(
          tester,
          inSheet(find.textContaining(RegExp(r'^\d\d:\d\d [AP]M$'))).first,
        );
        await shoot(tester, 'time-picker');
        final hour = (int.parse(start.substring(0, 2)) + 1) % 24;
        final typed = '${'$hour'.padLeft(2, '0')}:20';
        await tester.enterText(input('hh:mm AM/PM'), typed);
        await settle(tester);
        await tapAndSettle(tester, find.textContaining(':20 ').last);
        expect(draftOf(tester).startTime, typed);
        expect(draftOf(tester).endTime, isNot(end));
        expectSafe(draftOf(tester));
        await tapAndSettle(tester, inSheet(button('Save')));
        await waitFor(tester, find.textContaining('Meeting updated.'));
        await waitFor(tester, find.text('$_title Zoom edited'));
        final after = MeetingRoom.fromJson(
          await api.get('/meetings/${created.first}/room'),
        );
        expect(after.meeting.title, '$_title Zoom edited');
        expect(after.meeting.startAt.minute, 50); // :20 in India
        expect(after.meeting.endAt.difference(after.meeting.startAt), minutes);
        expect(after.videoLink, before.videoLink);
        await wait(tester, 5);
      });
      await part(tester, 'change link', () async {
        final id = created.last;
        go(tester, '$kMeetingsPath/$id');
        await waitFor(tester, find.text('$_title Google Meet'));
        Future<MeetingRoom> change(String from, String to) async {
          await tapAt(tester, button('Edit'));
          await waitFor(tester, find.byType(VideoField));
          await wait(tester, 2);
          await switchOff(tester, 'Email');
          await switchOff(tester, 'SMS');
          await tapAt(tester, inSheet(find.text(from)));
          await tapAndSettle(tester, find.text(to).last);
          expect(find.text('Select the provider.'), findsNothing);
          expect(find.text('Enter the meeting link.'), findsNothing);
          expect(draftOf(tester).videoLink, isEmpty);
          expectSafe(draftOf(tester));
          await tapAndSettle(tester, inSheet(button('Save')));
          await waitFor(tester, find.textContaining('Meeting updated.'));
          await wait(tester, 5);
          return MeetingRoom.fromJson(await api.get('/meetings/$id/room'));
        }

        final without = await change('Google Meet', 'No video link');
        expect(without.videoLink, null);
        expect(find.textContaining('Join ('), findsNothing);
        await shoot(tester, 'scheduled-link-removed');
        final zoom = await change('No video link', 'Zoom');
        expect(zoom.videoProvider, 'ZOOM');
        expect(zoom.videoLink, startsWith('https://'));
        expect(button('Join (Zoom)'), findsOneWidget);
      });
      await part(tester, 'people', () async {
        await tapAt(tester, button('People'));
        await wait(tester, 2);
        await shoot(tester, 'people');
        await tapAndSettle(tester, find.text('Add a person…'));
        expect(find.text('Search people…'), findsWidgets);
        await tester.tapAt(const Offset(200, 60)); // looked only, nobody added
        await settle(tester);
        await tapAndSettle(tester, find.byTooltip('Close'));
      });
      for (final (index, id) in [...created].indexed) {
        await part(tester, 'cancel $index', () async {
          go(tester, '$kMeetingsPath/$id');
          await waitFor(tester, button('Edit'));
          await tapAt(tester, button('Cancel'));
          if (index == 0) await shoot(tester, 'cancel');
          await tapAndSettle(tester, inDialog(button('Keep meeting')));
          expect(room(tester).meeting.isScheduled, true);
          await tapAt(tester, button('Cancel'));
          await tapAndSettle(tester, inDialog(button('Cancel meeting')));
          await waitFor(tester, find.textContaining('Meeting cancelled.'));
          await waitFor(tester, find.text('Cancelled'));
          await wait(tester, 5);
          expect(button('Edit'), findsNothing);
          expect(find.textContaining('Join ('), findsNothing);
          if (index == 0) await shoot(tester, 'cancelled');
        });
      }
    }

    // From here nothing reaches the server but reads

    final start = DateTime.now().toUtc();
    Map<String, dynamic> live({
      Map<String, dynamic> meeting = const {},
      Map<String, bool> can = const {},
      Map<String, dynamic> more = const {},
    }) {
      final json = _copy(real);
      (json['meeting'] as Map<String, dynamic>).addAll({
        'status': 'LIVE',
        'startedAt': start.toIso8601String(),
        'endedAt': null,
        'botStatus': 'IN_CALL',
        'aiError': null,
        'momSentAt': null,
        ...meeting,
      });
      (json['can'] as Map<String, dynamic>).addAll({
        'end': true,
        'remind': true,
        'review': true,
        'addPoint': true,
        'invite': true,
        ...can,
      });
      return json..addAll({
        'transcript': [],
        'drafts': [],
        'suggestions': [],
        'rejected': 0,
        'minutes': {'decisions': [], 'actions': []},
        ...more,
      });
    }

    Future<void> show(Map<String, dynamic> json) async {
      server.room = json;
      go(tester, kWarRoomPath);
      await wait(tester, 1);
      go(tester, '$kMeetingsPath/$finished');
      await waitFor(tester, find.byType(MinutesCard));
      await waitFor(tester, find.text(json['meeting']['title']));
    }

    await part(tester, 'live meeting', () async {
      final json = live();
      await show(json);
      expect(find.text('Waiting for the first words…'), findsOneWidget);
      expect(find.textContaining(RegExp(r'^\d\d:\d\d:\d\d$')), findsOneWidget);
      await shoot(tester, 'live-start');

      await scrollTo(tester, find.byType(LiveTranscript));
      final timer = Timer.periodic(const Duration(milliseconds: 400), (_) {
        final shown = json['transcript'] as List;
        if (shown.length < 16) shown.add(lines[shown.length]);
      });
      addTearDown(timer.cancel);
      await wait(tester, 11);
      timer.cancel();
      json['drafts'] = [
        {'speaker': 'J. Pegu', 'language': 'en', 'text': 'Majuli has 14 camps'},
      ];
      (json['transcript'] as List).add({
        ..._copy(lines[1]),
        'seq': 17,
        'text': 'Send the b*** to Jonai now.',
        'rawText': 'Um send, send the b*** to Jonai now.',
      });
      await wait(tester, 3);
      // Follows by itself
      expect(
        find.textContaining('Majuli has 14 camps').hitTestable(),
        findsOneWidget,
      );
      expect(find.text('unclear word').hitTestable(), findsOneWidget);
      expect(button('Jump to latest'), findsNothing);
      await shoot(tester, 'live-transcript');
      await tapAndSettle(tester, find.text('as captured'));
      expect(find.textContaining('Um send, send'), findsOneWidget);
      await shoot(tester, 'live-as-captured');
      // The server drops the oldest line: the open box stays with its line
      (json['transcript'] as List).removeAt(0);
      await wait(tester, 3);
      expect(find.textContaining('Um send, send'), findsOneWidget);
      await tapAndSettle(tester, find.text('Majuli has 14 camps'));
      expect(find.text('Still being transcribed'), findsOneWidget);
      await shoot(tester, 'live-draft-tooltip');

      await tester.drag(find.byType(LiveTranscript), const Offset(0, 260));
      await settle(tester);
      expect(button('Jump to latest'), findsOneWidget);
      await shoot(tester, 'live-paused');
      await tapAndSettle(tester, button('Jump to latest'));
      expect(button('Jump to latest'), findsNothing);

      await tapAt(tester, find.text('As spoken'));
      await shoot(tester, 'live-languages');
      await tapAndSettle(tester, find.text('हिन्दी').last);
      expect(
        find.textContaining('Translation is not switched on'),
        findsOneWidget,
      );
      await scrollTo(tester, find.byType(LiveTranscript));
      await shoot(tester, 'live-hindi');
      await tapAt(tester, find.text('हिन्दी').first);
      await tapAndSettle(tester, find.text('As spoken').last);

      server.onWrite = (path, _) => {'reminded': 1};
      await tapAt(tester, button("Remind people who haven't joined"));
      await waitFor(
        tester,
        find.textContaining("Reminded 1 person who hasn't"),
      );
      await shoot(tester, 'live-remind');
      await wait(tester, 5);
    });

    await part(tester, 'suggestions', () async {
      final due = start.add(const Duration(hours: 20)).toIso8601String();
      const owner = {
        'id': 'u-test',
        'name': 'Test Officer',
        'designation': null,
        'department': null,
      };
      final json = live(
        more: {
          'transcript': lines.take(12).toList(),
          'suggestions': [
            _item('s1', 'DECISION', 'TEST- Level 3 response continues.'),
            _item(
              's2',
              'ACTION',
              'TEST- Send 20,000 ORS sachets from the '
                  'warehouse to the camps before tonight.',
              {'owner': owner, 'dueAt': due},
            ),
            _item('s3', 'ACTION', 'TEST- Clear the approach road.', {
              'ownerName': 'D. Somebody',
            }),
            _item('s4', 'ACTION', 'TEST- Open two schools as camps.'),
          ],
          'minutes': {
            'decisions': [
              _item('d1', 'DECISION', 'TEST- Take two boats to Jonai.', {
                'status': 'APPROVED',
                'pendingChange': {
                  'text': 'TEST- Take three boats to Jonai.',
                  'owner': null,
                  'dueAt': null,
                  'cancel': false,
                  'sourceSeqs': [18, 21],
                  'at': due,
                },
              }),
            ],
            'actions': [
              _item('a1', 'ACTION', 'TEST- Send a generator to the camp.', {
                'status': 'APPROVED',
                'owner': owner,
                'dueAt': due,
                'district': {'id': 'x', 'name': 'Majuli'},
              }),
              _item('a2', 'ACTION', 'TEST- Prepare one advisory.', {
                'status': 'APPROVED',
                'origin': 'MANUAL',
                'conversionProblem': 'Choose an owner.',
                'pendingChange': {
                  'text': 'TEST- Prepare one advisory.',
                  'owner': null,
                  'dueAt': null,
                  'cancel': true,
                  'sourceSeqs': [30],
                  'at': due,
                },
              }),
              _item('a3', 'ACTION', 'TEST- Report the embankment.', {
                'status': 'APPROVED',
                'owner': owner,
                'dueAt': due,
                'district': {'id': 'x', 'name': 'Majuli'},
                'task': {'id': 't1', 'code': 'TSK-0000'},
              }),
            ],
          },
        },
      );
      (json['reasons'] as Map<String, dynamic>)['convert'] = null;
      final bodies = <String, dynamic>{};
      server.onWrite = (path, body) {
        bodies[path] = body;
        final [_, group, id, ...rest] = path.split('/');
        if (group != 'meeting-suggestions') return null;
        final waiting = json['suggestions'] as List;
        final minutes = json['minutes'] as Map<String, dynamic>;
        final all = [
          ...waiting,
          ...minutes['decisions'],
          ...minutes['actions'],
        ];
        final item =
            all.firstWhere((s) => s['id'] == id) as Map<String, dynamic>;
        final list = item['kind'] == 'ACTION' ? 'actions' : 'decisions';
        switch (rest.firstOrNull) {
          case 'approve':
            item.addAll({'status': 'APPROVED', 'text': body['text']});
            waiting.remove(item);
            (minutes[list] as List).add(item);
          case 'reject':
            waiting.remove(item);
            json['rejected']++;
          case 'pending' when body['action'] == 'remove':
            (minutes[list] as List).remove(item);
            json['rejected']++;
          case 'pending':
            item['pendingChange'] = null;
          case 'convert':
            item['task'] = {'id': 't2', 'code': 'TSK-0001'};
            return {
              'created': [item['task']],
              'message': 'Task TSK-0001 created.',
            };
          default:
            item.addAll({'text': body['text'], 'pendingChange': null});
        }
        return json;
      };
      await show(json);
      await wait(tester, 2);
      expect(find.textContaining('4 waiting'), findsOneWidget);
      await scrollTo(tester, find.byType(SuggestionQueue));
      await shoot(tester, 'suggestions');
      await scrollTo(tester, find.text('TEST- Prepare one advisory.').first);
      await shoot(tester, 'minutes-live');

      final text = inDialog(find.byType(AppTextInput));
      Finder card(String id, String label) => find.descendant(
        of: find.byKey(ValueKey(id)),
        matching: button(label),
      );
      await tapAt(tester, card('s1', 'Approve'));
      await waitFor(tester, find.text('Approved. It is in the minutes.'));
      expect(bodies['/meeting-suggestions/s1/approve'], {
        'text': 'TEST- Level 3 response continues.',
        'ownerUserId': null,
        'dueAt': null,
        'districtId': null,
      });
      expect(find.textContaining('3 waiting'), findsOneWidget);
      await shoot(tester, 'approved');

      await tapAt(tester, card('s2', 'Edit…'));
      await wait(tester, 2);
      await shoot(tester, 'approve-with-edits');
      await tester.enterText(text, 'TEST- changed before approving');
      await hideKeyboard(tester);
      await tapAndSettle(tester, inDialog(button('Approve')));
      await wait(tester, 1);
      expect(find.text('TEST- changed before approving'), findsOneWidget);
      expect(
        bodies['/meeting-suggestions/s2/approve']['ownerUserId'],
        'u-test',
      );
      expect(
        DateTime.parse(bodies['/meeting-suggestions/s2/approve']['dueAt']),
        // The form knows minutes only
        DateTime.utc(
          DateTime.parse(due).year,
          DateTime.parse(due).month,
          DateTime.parse(due).day,
          DateTime.parse(due).hour,
          DateTime.parse(due).minute,
        ),
      );

      await tapAt(tester, card('s3', 'Reject'));
      await tester.enterText(text, 'TEST- reason');
      await hideKeyboard(tester);
      await shoot(tester, 'reject');
      await tapAndSettle(tester, inDialog(button('Reject')));
      await waitFor(tester, find.text('1 suggestion rejected.'));
      expect(bodies['/meeting-suggestions/s3/reject'], {
        'reason': 'TEST- reason',
      });

      // Changes said later
      await tapAt(tester, button('Apply…'));
      expect(
        inDialog(find.text('TEST- Take three boats to Jonai.')),
        findsOneWidget,
      );
      await tapAndSettle(tester, inDialog(button('Save')));
      await wait(tester, 1);
      expect(button('Apply…'), findsNothing);
      await tapAt(tester, button('Remove from minutes'));
      await waitFor(tester, find.text('2 suggestions rejected.'));
      expect(find.text('TEST- Prepare one advisory.'), findsNothing);

      await tapAt(tester, card('a1', 'Convert to task'));
      await shoot(tester, 'convert');
      await tapAndSettle(tester, inDialog(button('Convert to task')));
      await waitFor(tester, find.text('Task TSK-0001 created.'));
      await waitFor(tester, find.text('Task TSK-0001'));

      await tapAt(tester, find.byTooltip('Edit item').first);
      await shoot(tester, 'edit-item');
      await tapAndSettle(tester, inDialog(button('Cancel')));

      // A refusal stays in the dialog
      server.onWrite = (_, _) => null;
      await tapAt(tester, button('Add point'));
      await shoot(tester, 'add-action');
      await tapAndSettle(tester, inDialog(find.text('hh:mm AM/PM')));
      await tester.enterText(input('hh:mm AM/PM'), '10:20 am');
      await settle(tester);
      await tapAndSettle(tester, find.text('10:20 AM').last);
      await scrollTo(tester, find.textContaining('Pick both a due date'));
      await shoot(tester, 'due-time-only');
      await tapAt(
        tester,
        inDialog(
          find.descendant(
            of: find.byType(TimeInput),
            matching: find.bySemanticsLabel('Clear selection'),
          ),
        ),
      );
      expect(find.textContaining('Pick both a due date'), findsNothing);
      await scrollTo(tester, inDialog(find.text('Decision')));
      await tapAndSettle(tester, inDialog(find.text('Decision')));
      await tester.enterText(text, 'TEST- refused');
      await hideKeyboard(tester);
      await tapAndSettle(tester, button('Add to minutes'));
      await wait(tester, 1);
      expect(inDialog(find.text('Refused by the test')), findsOneWidget);
      await shoot(tester, 'add-refused');
      await tapAndSettle(tester, inDialog(button('Cancel')));

      await tapAt(tester, button('End meeting'));
      await shoot(tester, 'end');
      final ended = live(
        meeting: {'status': 'COMPLETED', 'botStatus': 'ENDED'},
      );
      // No expect in here: it is not allowed while the tester pumps
      server.onWrite = (path, _) =>
          path.endsWith('/end') ? server.room = ended : null;
      await tapAndSettle(tester, inDialog(button('End meeting')));
      await waitFor(tester, find.text('Meeting ended.'));
      expect(find.text('Completed'), findsWidgets);
      await wait(tester, 5);
    });

    await part(tester, 'other states', () async {
      server.onWrite = (_, _) => null;
      final states = {
        'waiting': live(
          meeting: {
            'botStatus': 'WAITING',
            'transcriptSource': 'VEXA',
            'videoProvider': 'GOOGLE_MEET',
            'videoLink': 'https://meet.google.com/abc-defg-hij',
          },
          can: {'sendBot': true},
        ),
        'failed': live(
          meeting: {
            'botStatus': 'FAILED',
            'transcriptSource': 'VEXA',
            'botError': 'The note-taker was not let into the call.',
            'aiError':
                'The AI answer could not be read. Suggestions will be '
                'tried again with the next lines.',
            'videoProvider': 'ZOOM',
            'videoLink': 'https://zoom.us/j/12345678901',
          },
          can: {'sendBot': true, 'simulate': true},
        ),
        'paste-link': live(
          meeting: {'botStatus': 'NONE', 'transcriptSource': null},
          can: {'pasteLink': true, 'simulate': true},
        ),
        'not-held': live(
          meeting: {
            'status': 'NOT_HELD',
            'botStatus': 'NONE',
            'transcriptSource': null,
            'startedAt': null,
          },
          can: {'end': false, 'remind': false, 'invite': false},
        ),
        'scheduled': live(
          meeting: {
            'status': 'SCHEDULED',
            'botStatus': 'NONE',
            'transcriptSource': null,
            'startedAt': null,
          },
          can: {
            'end': false,
            'remind': false,
            'start': true,
            'simulate': true,
            'edit': true,
            'cancel': true,
          },
        ),
      };
      for (final MapEntry(:key, :value) in states.entries) {
        await show(value);
        await shoot(tester, 'state-$key');
        if (key != 'paste-link') continue;
        final field = find.widgetWithText(
          AppTextInput,
          'https://meet.google.com/abc-defg-hij',
        );
        await scrollTo(tester, field);
        await tester.enterText(field, 'https://example.com');
        await settle(tester);
        await tapAt(tester, button('Start note-taker'));
        await shoot(tester, 'paste-link-error');
        await hideKeyboard(tester);
      }

      // Looked only, never saved
      await show(states['scheduled']!);
      await tapAt(tester, button('Edit'));
      await waitFor(tester, find.byType(VideoField));
      await wait(tester, 2);
      await tapAt(tester, find.text('Google Meet'));
      await tapAndSettle(tester, find.text('No video link').last);
      expect(find.text('Select the provider.'), findsNothing);
      expect(draftOf(tester).videoLink, isEmpty);
      await scrollTo(tester, find.byType(VideoField));
      await shoot(tester, 'edit-link-removed');
      await tapAndSettle(tester, inSheet(button('Cancel')));
      await tapAndSettle(tester, find.text('Discard'));

      // Not the editor
      final other = live(
        can: {'review': false, 'addPoint': false},
        more: {
          'suggestions': [_item('s1', 'DECISION', 'TEST- hidden')],
        },
      );
      (other['reasons'] as Map<String, dynamic>)['review'] =
          'Only the editor, Test Officer, approves suggestions.';
      await show(other);
      await scrollTo(tester, find.byType(MinutesCard));
      expect(find.text('TEST- hidden'), findsNothing);
      expect(
        find.textContaining('Only the editor, Test Officer'),
        findsOneWidget,
      );
      await shoot(tester, 'not-editor');
    });
    server.room = null;

    await part(tester, 'not found', () async {
      go(tester, '$kMeetingsPath/doesnotexist');
      await wait(tester, 3);
      expect(find.byType(MinutesCard), findsNothing);
      await shoot(tester, 'not-found');
    });

    // Looks and errors only: this form is never saved
    await part(tester, 'form', () async {
      go(tester, '$kMeetingsPath/$finished');
      await waitFor(tester, find.byType(MinutesCard));
      server.writes.clear();
      await tapAt(tester, find.text('New emergency meeting'));
      await waitFor(tester, find.text('Start now and notify everyone'));
      await wait(tester, 2);
      await shoot(tester, 'form-start-now');
      await switchOff(tester, 'Start now');
      expect(find.text('Schedule for later'), findsOneWidget);
      await shoot(tester, 'form-schedule');
      await tapAt(tester, find.text('Schedule for later'));
      await waitFor(tester, find.text('Title is required.'));
      await shoot(tester, 'form-errors');
      await scrollTo(tester, find.text('Add at least one member or guest.'));
      await shoot(tester, 'form-members-error');
      final guest = input('Guest email');
      await scrollTo(tester, guest);
      await tester.enterText(guest, 'wrong');
      await hideKeyboard(tester);
      await tapAt(tester, button('Add guest'));
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      // Not enterText: the phone's keyboard puts the old text back
      tester.widget<AppTextInput>(guest).controller.text =
          'test.guest@example.com';
      await settle(tester);
      await tapAt(tester, button('Add guest'));
      expect(find.text('Add at least one member or guest.'), findsNothing);
      await shoot(tester, 'form-guest');
      await scrollTo(tester, find.byType(VideoField));
      await shoot(tester, 'form-bottom');
      await tapAndSettle(tester, inSheet(button('Cancel')));
      await shoot(tester, 'form-discard');
      await tapAndSettle(tester, find.text('Discard'));
      expect(find.byType(AppSheet), findsNothing);
      expect(server.writes, isEmpty);
    });

    theme(tester, ThemeMode.system);
    await settle(tester);
    expect(problems, isEmpty);
  });
}
