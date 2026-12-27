import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_dialog.dart';
import 'package:sahayak_mobile/components/app_sheet.dart';
import 'package:sahayak_mobile/components/forms/date_time_pickers.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/models/suggestion.dart';
import 'package:sahayak_mobile/screens/meetings/live_transcript.dart';
import 'package:sahayak_mobile/screens/meetings/meeting_rules.dart';
import 'package:sahayak_mobile/screens/meetings/meetings_constants.dart';
import 'package:sahayak_mobile/screens/meetings/pending_note.dart';
import 'package:sahayak_mobile/screens/meetings/transcript_line_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_test.dart';
import 'meetings_fixtures.dart';

Finder _button(String label) => find.widgetWithText(AppButton, label);

Finder _inDialog(Finder target) =>
    find.descendant(of: find.byType(AppDialog), matching: target);

Map<String, dynamic> _bodyOf(http.Request request) => jsonDecode(request.body);

Map<String, dynamic> _live({
  Map<String, dynamic> meeting = const {},
  Map<String, bool> can = const {},
  Map<String, dynamic> room = const {},
}) => meetingRoom(
  'next',
  status: 'LIVE',
  meeting: {'startedAt': DateTime.now().toIso8601String(), ...meeting},
  can: can,
  room: room,
);

void main() {
  test('only links of a Meet or Zoom call are taken', () {
    for (final good in [
      ' https://meet.google.com/abc-defg-hij ',
      'https://meet.google.com/ABC-defg-hij?authuser=0',
      'https://zoom.us/j/123456789',
      'https://us05web.zoom.us/j/81234567890?pwd=x',
      'https://zoom.us/wc/w/12345678901',
    ]) {
      expect(isCallLink(good), true, reason: good);
    }
    for (final bad in [
      '',
      'http://meet.google.com/abc-defg-hij',
      'https://meet.google.com/',
      'https://meet.google.com/abcdefghij',
      'https://meet.google.com.example.com/abc-defg-hij',
      'https://notzoom.us/j/123456789',
      'https://zoom.us/j/12345678',
      'https://zoom.us/j',
      'https://meet.google.com/%zz',
    ]) {
      expect(isCallLink(bad), false, reason: bad);
    }
  });

  test('a masked word is found only when it stands alone', () {
    expect(hasMaskedWord('send the h*** now'), true);
    expect(hasMaskedWord('क***'), true);
    for (final text in [null, 'boats', 'ah***', 'h****', 'h***x', '***']) {
      expect(hasMaskedWord(text), false, reason: '$text');
    }
  });

  test('the timer counts hours and never goes below zero', () {
    final start = DateTime.utc(2026, 6, 20);
    String after(Duration time) => meetingTimer(start, start.add(time));
    expect(after(const Duration(hours: 1, minutes: 2, seconds: 7)), '01:02:07');
    expect(after(const Duration(hours: 100)), '100:00:00');
    expect(after(const Duration(seconds: -5)), '00:00:00');
  });

  test('a held change names only what differs', () {
    Suggestion item(Map<String, dynamic> change) => Suggestion.fromJson(
      suggestion(
        'a',
        more: {
          'owner': {'id': 'u1', 'name': 'Asha Test'},
          'dueAt': '2026-06-20T09:00:00.000Z',
          'pendingChange': {
            'text': 'TEST- a',
            'owner': null,
            'dueAt': null,
            'cancel': false,
            'sourceSeqs': [4, 9, 7],
            ...change,
          },
        },
      ),
    );
    expect(item({}).pendingChange!.line, 9);
    expect(pendingDifferences(item({})), isEmpty);
    expect(
      pendingDifferences(
        item({
          'text': 'Two boats',
          'owner': {'id': 'u2', 'name': 'Binod Test'},
          'dueAt': '2026-06-20T10:00:00.000Z',
        }),
      ),
      ['“Two boats”', 'Owner: Binod Test', 'Due: 20-Jun-2026, 03:30 PM'],
    );
    expect(pendingDifferences(item({'text': 'x', 'cancel': true})), isEmpty);
  });

  testWidgets('starts the simulated meeting and shows the room it returns', (
    tester,
  ) async {
    final server = await openPage(
      tester,
      room: meetingRoom('next', can: {'start': true, 'simulate': true}),
    );
    expect(find.text('No video link.'), findsOneWidget);
    expect(_button('Start now'), findsOneWidget);
    expect(find.textContaining('No Google Meet or Zoom link'), findsOneWidget);
    expect(find.text('No transcript.'), findsOneWidget);

    server.room = _live(
      meeting: {'botStatus': 'IN_CALL', 'transcriptSource': 'SIMULATOR'},
      can: {'end': true, 'remind': true},
    );
    server.onWrite = (_) => FakeServer.json(server.room);
    await tap(tester, _button('Start simulated meeting'));
    expect(server.writes.single.url.path, '/api/meetings/next/simulate');
    expect(server.writes.single.body, '{}');
    expect(find.textContaining('Simulated meeting started.'), findsOneWidget);
    expect(find.text('Waiting for the first words…'), findsOneWidget);
    expect(find.text('Note-taker in the call'), findsOneWidget);
    // The help is about a real note-taker
    expect(find.textContaining('The note-taker is listening'), findsNothing);
    expect(find.textContaining(RegExp(r'^00:00:0\d$')), findsOneWidget);

    server.onWrite = (_) => FakeServer.json({'reminded': 2});
    await tap(tester, _button("Remind people who haven't joined"));
    expect(server.writes.last.body, '');
    expect(find.text("Reminded 2 people who haven't joined."), findsOneWidget);

    server.room = meetingRoom('next', status: 'COMPLETED');
    server.onWrite = (_) => FakeServer.json(server.room);
    await tap(tester, _button('End meeting'));
    await tap(tester, _inDialog(_button('End meeting')));
    expect(server.writes.last.url.path, '/api/meetings/next/end');
    expect(find.byType(AppDialog), findsNothing);
    expect(find.text('Meeting ended.'), findsOneWidget);
    expect(find.text('No video link.'), findsNothing);
    await close(tester);
  });

  testWidgets('Start now sends a real start, and a refusal is shown', (
    tester,
  ) async {
    final server = await openPage(
      tester,
      room: meetingRoom('next', can: {'start': true, 'simulate': true}),
    );
    server.onWrite = (_) => FakeServer.error(409, 'Too late.');
    await tap(tester, _button('Start now'));
    expect(_bodyOf(server.writes.single), {'simulate': false});
    expect(find.text('Too late.'), findsOneWidget);
    expect(tester.widget<AppButton>(_button('Start now')).busy, false);
    await close(tester);
  });

  testWidgets('sends the note-taker to a pasted link', (tester) async {
    final server = await openPage(
      tester,
      textScale: 1.5,
      room: _live(can: {'pasteLink': true, 'simulate': true}),
    );
    expect(
      find.textContaining('The note-taker joins Google Meet and Zoom calls.'),
      findsOneWidget,
    );
    final field = find.descendant(
      of: find.byType(MaterialApp),
      matching: find.byType(TextField),
    );
    expect(
      tester.widget<AppButton>(_button('Start note-taker')).onPressed,
      null,
    );
    await type(tester, field, 'https://example.com');
    expect(find.text(kCallLinkHint), findsNothing); // still typing
    await tap(tester, _button('Start note-taker'));
    expect(find.text(kCallLinkHint), findsOneWidget);
    expect(server.writes, isEmpty);

    const link = 'https://meet.google.com/abc-defg-hij';
    await type(tester, field, ' $link ');
    server.onWrite = (_) => FakeServer.error(
      400,
      'Invalid',
      fields: {'videoLink': 'The call is full.'},
    );
    await tap(tester, _button('Start note-taker'));
    expect(find.text('The call is full.'), findsOneWidget);

    server.room = _live(
      meeting: {
        'botStatus': 'WAITING',
        'transcriptSource': 'VEXA',
        'videoLink': link,
        'videoProvider': 'GOOGLE_MEET',
      },
      can: {'sendBot': true},
    );
    server.onWrite = (_) => FakeServer.json(server.room);
    await tap(tester, _button('Start note-taker'));
    expect(_bodyOf(server.writes.last), {'videoLink': link});
    expect(find.text(kNoteTakerSent), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(_button('Join (Google Meet)'), findsOneWidget);
    expect(_button('Send the note-taker again'), findsOneWidget);
    expect(find.text(kBotStatusHelp['WAITING']!), findsOneWidget);
    await close(tester);
  });

  testWidgets('shows problems, and no Join for who is in the call', (
    tester,
  ) async {
    await openPage(
      tester,
      room: _live(
        meeting: {
          'botStatus': 'IN_CALL',
          'botError': 'Bot problem',
          'aiError': 'AI problem',
          'videoSyncError': 'Only when completed',
          'transcriptSource': 'VEXA',
          'videoLink': 'https://zoom.us/j/123456789',
          'videoProvider': 'ZOOM',
        },
        room: {
          'invitees': [
            {
              'id': 'a0',
              'userId': 'u0',
              'name': 'Test User',
              'guest': false,
              'joined': true,
              'inCall': true,
            },
          ],
        },
      ),
    );
    expect(find.text("You're in the call"), findsOneWidget);
    expect(_button('Join (Zoom)'), findsNothing);
    expect(find.text('Bot problem'), findsOneWidget);
    expect(find.text('AI problem'), findsOneWidget);
    expect(find.text('Only when completed'), findsNothing);
    expect(find.text(kBotStatusHelp['IN_CALL']!), findsNothing);
    await close(tester);
  });

  testWidgets('the transcript in another language', (tester) async {
    final server = await openPage(
      tester,
      textScale: 1.5,
      room: _live(
        room: {
          'transcript': [
            transcriptLine(1, 'Send boats', more: {'rawText': 'um send boats'}),
            transcriptLine(
              2,
              'नाव भेजो',
              more: {
                'language': 'hi',
                'translations': {'en': 'Send the h*** now'},
              },
            ),
            transcriptLine(3, 'নাও', more: {'language': 'as'}),
            transcriptLine(
              4,
              'grow',
              more: {'language': 'und', 'settled': false},
            ),
          ],
          'drafts': [
            {'speaker': 'Binod Test', 'language': 'en', 'text': 'and then'},
            {'speaker': 'Charu Test', 'language': 'en', 'text': ''},
          ],
        },
      ),
    );
    final list = find.descendant(
      of: find.byType(LiveTranscript),
      matching: find.byType(ListView),
    );
    expect(find.text('and then'), findsOneWidget);
    await tester.ensureVisible(list);
    await tester.pump();
    await tester.drag(list, const Offset(0, 200)); // to the first line
    await pump(tester);
    expect(find.text('02:30:05 PM'), findsWidgets);
    expect(find.text('Send the h*** now'), findsNothing);
    expect(find.text('unclear word'), findsNothing);

    await tap(tester, find.text('as captured').first);
    expect(find.textContaining('um send boats'), findsOneWidget);
    await tap(tester, find.textContaining('um send boats'));
    expect(find.textContaining('um send boats'), findsNothing);

    await tap(tester, find.text('As spoken'));
    await tap(tester, find.text('English').last);
    expect(find.text('Send the h*** now'), findsOneWidget);
    expect(find.text('नाव भेजो'), findsOneWidget); // the original, smaller
    expect(find.text('unclear word'), findsOneWidget);
    expect(find.text('not translated'), findsOneWidget); // not the growing line
    expect(find.textContaining('Translation is not switched on'), findsOne);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString(kTranscriptViewKey), 'en');

    server.room = {...server.room!, 'translating': true};
    await tester.pump(kLiveMeetingPoll);
    await pump(tester);
    expect(find.text('translating…'), findsOneWidget);
    await close(tester);
  });

  testWidgets('follows the newest line until the reader scrolls up', (
    tester,
  ) async {
    List<Map<String, dynamic>> lines(int count) => [
      for (var i = 1; i <= count; i++)
        transcriptLine(i, 'Line $i ${'with more words ' * (i % 7)}'),
    ];
    final server = await openPage(
      tester,
      room: _live(room: {'transcript': lines(300)}),
    );
    Future<void> grow(int count) async {
      server.room = _live(room: {'transcript': lines(count)});
      await tester.pump(kLiveMeetingPoll);
      await pump(tester);
    }

    final list = find.descendant(
      of: find.byType(LiveTranscript),
      matching: find.byType(ListView),
    );
    await tester.ensureVisible(list);
    await pump(tester);
    expect(find.textContaining('Line 300 '), findsOneWidget);
    await grow(302);
    expect(find.textContaining('Line 302 '), findsOneWidget);
    expect(_button('Jump to latest'), findsNothing);

    await tester.drag(list, const Offset(0, 300));
    await pump(tester);
    expect(_button('Jump to latest'), findsOneWidget);
    await grow(310);
    expect(find.textContaining('Line 310 '), findsNothing);

    await tester.tap(_button('Jump to latest'));
    await pump(tester);
    expect(find.textContaining('Line 310 '), findsOneWidget);
    expect(_button('Jump to latest'), findsNothing);

    // At its end the page goes on
    final page = Scrollable.of(tester.element(find.byType(LiveTranscript)));
    final before = page.position.pixels;
    await tester.drag(list, const Offset(0, -200));
    await pump(tester);
    expect(page.position.pixels, greaterThan(before + 100));
    await close(tester);
  });

  testWidgets('open exact words stay with their line', (tester) async {
    // The server sends only the newest lines
    Map<String, dynamic> from(int first) => _live(
      room: {
        'transcript': [
          for (var i = first; i < first + 5; i++)
            transcriptLine(i, 'Line $i', more: {'rawText': 'um line $i'}),
        ],
        'drafts': [
          {'speaker': 'Binod Test', 'language': 'en', 'text': 'and then'},
        ],
      },
    );
    final server = await openPage(tester, room: from(1));
    final line = find.ancestor(
      of: find.text('Line 4'),
      matching: find.byType(TranscriptLineView),
    );
    await tap(
      tester,
      find.descendant(of: line, matching: find.text('as captured')),
    );
    expect(find.textContaining('um line 4'), findsOneWidget);
    server.room = from(2);
    await tester.pump(kLiveMeetingPoll);
    await pump(tester);
    expect(find.text('Line 6'), findsOneWidget);
    expect(find.textContaining('um line'), findsOneWidget);
    expect(find.textContaining('um line 4'), findsOneWidget);

    await tap(tester, find.text('and then'));
    expect(find.text('Still being transcribed'), findsOneWidget);
    await close(tester);
  });

  testWidgets('the editor approves, edits and rejects suggestions', (
    tester,
  ) async {
    final room = meetingRoom(
      'next',
      status: 'COMPLETED',
      can: {'review': true, 'addPoint': true},
      room: {
        'rejected': 1,
        'suggestions': [
          suggestion(
            'one',
            more: {
              'owner': {'id': 'u1', 'name': 'Asha Test'},
              'dueAt': '2099-06-20T09:00:00.000Z',
            },
          ),
          suggestion('two', more: {'ownerName': 'Gogoi'}),
        ],
      },
    );
    final server = await openPage(tester, textScale: 1.5, room: room);
    expect(find.text('ACTION ITEM · AI SUGGESTION'), findsNWidgets(2));
    expect(find.text('“Gogoi” (not matched) · no due time'), findsOneWidget);
    expect(find.text('1 suggestion rejected.'), findsOneWidget);
    server.onWrite = (_) => FakeServer.json(room);

    await tap(tester, _button('Approve').first);
    expect(server.writes.last.url.path, '/api/meeting-suggestions/one/approve');
    expect(_bodyOf(server.writes.last), {
      'text': 'TEST- one',
      'ownerUserId': 'u1',
      'dueAt': '2099-06-20T09:00:00.000Z',
      'districtId': null,
    });
    expect(find.text('Approved. It is in the minutes.'), findsOneWidget);
    await tester.pump(kToastDuration);

    await tap(tester, _button('Edit…').last);
    expect(find.text('Approve action item'), findsOneWidget);
    expect(find.textContaining('Heard as owner: “Gogoi”.'), findsOneWidget);
    await tap(tester, find.text('Select a person'));
    await tap(tester, find.text('Binod Test'));
    expect(find.text('Majuli'), findsOneWidget); // the owner's district
    await tap(tester, _inDialog(find.text('hh:mm AM/PM')));
    await tap(tester, find.text('12:00 AM'));
    expect(
      find.text('Pick both a due date and a time, or neither.'),
      findsOneWidget,
    );
    final approve = _inDialog(_button('Approve'));
    expect(tester.widget<AppButton>(approve).onPressed, null);
    final clear = _inDialog(
      find.descendant(
        of: find.byType(TimeInput),
        matching: find.bySemanticsLabel('Clear selection'),
      ),
    );
    await tap(tester, clear);
    expect(find.textContaining('Pick both a due date'), findsNothing);
    expect(tester.widget<AppButton>(approve).onPressed, isNotNull);
    await tap(tester, _inDialog(find.byTooltip('Close')));

    await tap(tester, _button('Reject').last);
    server.onWrite = (_) =>
        FakeServer.error(409, 'This suggestion was already decided.');
    await tap(tester, _inDialog(_button('Reject')));
    expect(_bodyOf(server.writes.last), {'reason': null});
    expect(
      _inDialog(find.text('This suggestion was already decided.')),
      findsOneWidget,
    );
    server.onWrite = (_) => FakeServer.json(room);
    await type(tester, find.byType(TextField), ' Twice ');
    await tap(tester, _inDialog(_button('Reject')));
    expect(_bodyOf(server.writes.last), {'reason': 'Twice'});
    expect(find.text('Rejected.'), findsOneWidget);

    await tap(tester, _button('Add point'));
    await tap(tester, find.text('Decision'));
    expect(find.text('Owner'), findsNothing);
    await type(tester, find.byType(TextField), 'TEST- point');
    await tap(tester, _button('Add to minutes'));
    expect(server.writes.last.url.path, '/api/meetings/next/minutes/items');
    expect(_bodyOf(server.writes.last), {
      'kind': 'DECISION',
      'text': 'TEST- point',
      'ownerUserId': null,
      'dueAt': null,
      'districtId': null,
    });
    expect(find.text('Decision added to the minutes.'), findsOneWidget);
    await close(tester);
  });

  testWidgets('converts an action item and shares the minutes', (tester) async {
    final room = meetingRoom(
      'next',
      status: 'COMPLETED',
      meeting: {'momSentAt': '2026-06-20T11:00:00.000Z'},
      can: {'review': true, 'share': true},
      room: {
        'minutes': {
          'decisions': [
            suggestion(
              'dec',
              kind: 'DECISION',
              status: 'APPROVED',
              more: {'origin': 'MANUAL'},
            ),
          ],
          'actions': [
            suggestion(
              'ready',
              status: 'APPROVED',
              more: {
                'owner': {'id': 'u1', 'name': 'Asha Test'},
                'dueAt': '2099-06-20T09:00:00.000Z',
                'district': {'id': 'x1', 'name': 'Dhemaji'},
              },
            ),
            suggestion(
              'bare',
              status: 'APPROVED',
              more: {'conversionProblem': 'Choose an owner.'},
            ),
            suggestion(
              'done',
              status: 'APPROVED',
              more: {
                'task': {'id': 't1', 'code': 'T-0012'},
              },
            ),
          ],
        },
      },
    );
    final server = await openPage(tester, textScale: 1.5, room: room);
    expect(find.text('Added by the editor'), findsOneWidget);
    expect(
      find.text('Asha Test · due 20-Jun-2099, 02:30 PM · Dhemaji'),
      findsOneWidget,
    );
    expect(find.text('Choose an owner.'), findsOneWidget);
    final convert = _button('Convert to task');
    expect(convert, findsNWidgets(2)); // not on the one that is a task
    expect(tester.widget<AppButton>(convert.last).onPressed, null);

    server.onWrite = (_) => FakeServer.json({
      'created': [
        {'id': 't2', 'code': 'T-0013'},
      ],
      'message': 'Task T-0013 created.',
    });
    await tap(tester, convert.first);
    expect(
      find.textContaining('“TEST- ready” becomes a task for Asha Test'),
      findsOneWidget,
    );
    await tap(tester, _inDialog(convert));
    expect(
      server.writes.single.url.path,
      '/api/meeting-suggestions/ready/convert',
    );
    expect(find.text('Task T-0013 created.'), findsOneWidget);

    server.onWrite = (_) => FakeServer.json({'notified': 1});
    await tap(tester, _button('Share minutes'));
    expect(
      find.textContaining('last shared on 20-Jun-2026, 04:30 PM.'),
      findsOneWidget,
    );
    await tap(tester, _inDialog(_button('Share minutes')));
    expect(server.writes.last.url.path, '/api/meetings/next/send-mom');
    expect(find.text('Minutes emailed to 1 person.'), findsOneWidget);

    // An item that is a task: the task follows
    server.onWrite = (_) => FakeServer.json(room);
    await tap(tester, find.byTooltip('Edit item').last);
    expect(find.textContaining('This item is task T-0012'), findsOneWidget);
    await tap(tester, _inDialog(_button('Save')));
    expect(server.writes.last.method, 'PATCH');
    expect(find.textContaining('Saved. Task T-0012 was changed'), findsOne);

    await tap(tester, _button('Task T-0012'));
    expect(find.byType(AppSheet), findsOneWidget);
    await close(tester);
  });

  testWidgets('a change said later is applied, kept or carried out', (
    tester,
  ) async {
    Map<String, dynamic> change({bool cancel = false}) => {
      'pendingChange': {
        'text': 'Two boats',
        'owner': {'id': 'u2', 'name': 'Binod Test'},
        'dueAt': null,
        'cancel': cancel,
        'sourceSeqs': [12],
        'at': '2026-06-20T09:00:00.000Z',
      },
    };
    final room = meetingRoom(
      'next',
      status: 'COMPLETED',
      can: {'review': true},
      room: {
        'suggestions': [suggestion('wait', more: change(cancel: true))],
        'minutes': {
          'decisions': [
            suggestion(
              'off',
              kind: 'DECISION',
              status: 'APPROVED',
              more: change(cancel: true),
            ),
          ],
          'actions': [suggestion('chg', status: 'APPROVED', more: change())],
        },
      },
    );
    final server = await openPage(tester, textScale: 1.5, room: room);
    server.onWrite = (_) => FakeServer.json(room);
    expect(
      find.text('Said later in the meeting (line 12): a change.'),
      findsOneWidget,
    );
    await tap(tester, _button('Apply…'));
    expect(find.widgetWithText(TextField, 'Two boats'), findsOneWidget);
    expect(_inDialog(find.text('Binod Test')), findsOneWidget);
    await tap(tester, _inDialog(_button('Save')));
    expect(server.writes.last.url.path, '/api/meeting-suggestions/chg');
    expect(_bodyOf(server.writes.last)['ownerUserId'], 'u2');

    await tap(tester, _button('Dismiss'));
    expect(_bodyOf(server.writes.last), {'action': 'dismiss'});
    expect(find.text('Kept as it is.'), findsOneWidget);
    await tap(tester, _button('Remove from minutes'));
    expect(server.writes.last.url.path, '/api/meeting-suggestions/off/pending');
    expect(_bodyOf(server.writes.last), {'action': 'remove'});

    await tap(tester, _button('Reject').first);
    expect(
      find.widgetWithText(TextField, 'Called off later in the meeting.'),
      findsOneWidget,
    );
    await close(tester);
  });

  testWidgets('who is not the editor only sees why; the editor changes', (
    tester,
  ) async {
    final room = meetingRoom(
      'next',
      status: 'COMPLETED',
      can: {'changeEditor': true},
      room: {
        'suggestions': [suggestion('one')],
        'reasons': {
          'review': 'Only the editor, Binod Test, approves suggestions.',
          'convert': null,
        },
      },
    );
    final server = await openPage(tester, room: room);
    expect(
      find.text('Only the editor, Binod Test, approves suggestions.'),
      findsOneWidget,
    );
    expect(_button('Approve'), findsNothing);

    server.onWrite = (_) => FakeServer.json(
      meetingRoom(
        'next',
        status: 'COMPLETED',
        meeting: {
          'editor': {'id': 'u1', 'name': 'Asha Test'},
        },
      ),
    );
    await tap(tester, _button('Change editor'));
    await tap(tester, find.text('Select a person'));
    await tap(tester, find.text('Asha Test'));
    await tap(tester, _button('Save'));
    expect(_bodyOf(server.writes.last), {'editorUserId': 'u1'});
    expect(find.text('Editor is now Asha Test.'), findsOneWidget);
    await close(tester);
  });
}
