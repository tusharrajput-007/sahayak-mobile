import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/forms/app_text_input.dart';
import 'package:sahayak_mobile/components/forms/user_picker.dart';
import 'package:sahayak_mobile/models/meeting.dart';
import 'package:sahayak_mobile/screens/meetings/meeting_draft.dart';
import 'package:sahayak_mobile/screens/meetings/meeting_messages.dart';
import 'package:sahayak_mobile/screens/meetings/meeting_picker.dart';

import 'api_test.dart';
import 'meetings_fixtures.dart';

void main() {
  group('the draft', () {
    // 11:20 PM in India
    final late = DateTime.utc(2026, 12, 31, 17, 50);

    test('starts at the next whole hour, over midnight and new year', () {
      final draft = MeetingDraft.create(now: late);
      expect((draft.startDate, draft.startTime), ('2027-01-01', '00:00'));
      expect((draft.endDate, draft.endTime), ('2027-01-01', '01:00'));
      final json = draft.toJson(whatsappEnabled: false);
      expect(json['startAt'], '2026-12-31T18:30:00.000Z');
      expect(json['endAt'], '2026-12-31T19:30:00.000Z');
    });

    test('moving the start keeps the duration, moving the end does not', () {
      final draft = MeetingDraft.create(now: DateTime.utc(2026, 6, 20, 4));
      draft.endTime = '12:30'; // 10:00 to 12:30
      expect(draft.startTime, '10:00');
      draft.moveStart(time: '23:00');
      expect((draft.endDate, draft.endTime), ('2026-06-21', '01:30'));
      expect(draft.endDayOffset, 1);

      draft.endDate = '2026-06-20'; // now before the start
      expect(draft.endError(), 'End must be after start.');
      draft.moveStart(date: '2026-06-22');
      expect((draft.endDate, draft.endTime), ('2026-06-23', '00:00'));
      expect(draft.endError(), null);
    });

    test('Start now ignores hidden times that are wrong', () {
      final draft = MeetingDraft.create(now: late, startNow: true)
        ..endTime = '00:00';
      expect(draft.endError(), null);
      expect(
        draft.toJson(whatsappEnabled: true)['endAt'],
        '2026-12-31T19:30:00.000Z',
      );
    });

    test('a link needs a provider, a provider a link unless automatic', () {
      final draft = MeetingDraft.create();
      expect(draft.linkError(isAutomatic: false), null);
      draft.videoProvider = 'ZOOM';
      expect(draft.linkError(isAutomatic: true), null);
      expect(draft.linkError(isAutomatic: false), 'Enter the meeting link.');
      for (final bad in [
        'http://zoom.us/j/1',
        'https://',
        'zoom',
        'https://a b',
      ]) {
        draft.videoLink = bad;
        expect(
          draft.linkError(isAutomatic: false),
          'Enter a valid https:// link.',
          reason: bad,
        );
      }
      draft
        ..videoLink = ' https://zoom.us/j/1?pwd=x '
        ..videoProvider = null;
      expect(draft.linkError(isAutomatic: false), null);
      expect(draft.providerError(), 'Select the provider.');
    });

    test('a guest is checked, cleaned and added once', () {
      String? errorOf(String email, [String mobile = '']) =>
          parseGuest(email, '', mobile, const [Guest('a@example.com')]).error;
      expect(errorOf(' '), 'Email is required.');
      expect(errorOf('a@example'), 'Enter a valid email address.');
      expect(errorOf('A@Example.com'), 'a@example.com is already added.');
      expect(
        errorOf('b@example.com', '12345'),
        'Enter a 10-digit mobile number starting with 6, 7, 8 or 9.',
      );
      final guest = parseGuest(' B@Example.com ', ' Bo ', '', const []).guest!;
      expect(guest.toJson(), {
        'email': 'b@example.com',
        'name': 'Bo',
        'mobile': null,
      });
    });
  });

  test('the line of a meeting follows its status', () {
    String line(String status, {String? startedAt}) => meetingLine(
      MeetingListItem.fromJson(meetingItem('x', status, startedAt: startedAt)),
    );
    expect(
      line('LIVE', startedAt: '2026-06-20T09:05:00Z'),
      'live, started 02:35 PM · 3 of 7 joined',
    );
    expect(line('SCHEDULED'), '20-Jun-2026, 02:30 PM · 7 invited');
    expect(line('CANCELLED'), '20-Jun-2026 · cancelled');
    expect(line('NOT_HELD'), '20-Jun-2026, 02:30 PM · not held');
    expect(line('COMPLETED'), '20-Jun-2026 · 1:30 hrs · 7 attendees');
  });

  test('the messages after a save', () {
    String notified(int people, List<String> channels) =>
        notifiedText({'people': people, 'channels': channels});
    expect(notified(0, []), 'Nobody new was notified.');
    expect(notified(1, []), '1 person notified in SAHAYAK.');
    expect(
      notified(7, ['Email', 'SMS']),
      '7 people notified by Email and SMS.',
    );
    expect(videoWarning(savedMeeting, isNew: true), null);
    expect(
      videoWarning({...savedMeeting, 'videoFailed': 'create'}, isNew: true),
      'Meeting created, but the Zoom meeting could not be created. '
      "Use 'Create Zoom meeting' on the meeting page to try again. "
      '2 people notified in SAHAYAK.',
    );
    expect(leftoverWarning(savedMeeting), null);
    expect(
      leftoverWarning({
        ...savedMeeting,
        'videoLeftover': {
          'provider': 'GOOGLE_MEET',
          'account': 'meet@example.com',
          'eventId': 'e1',
          'startAt': '2026-06-20T09:00:00Z',
          'error': 'Not found.',
        },
      }),
      'The old Google Calendar event could not be deleted (Google Meet account '
      'meet@example.com, id e1, meeting time 20-Jun-2026, 02:30 PM). '
      'Delete it by hand in that Google calendar. Not found.',
    );
  });

  group('the page', () {
    late MeetingsServer server;

    Finder title(String id) =>
        find.text('TEST- $id with a title that is too long for one line');
    Map<String, dynamic> lastBody() => jsonDecode(server.writes.last.body);

    testWidgets(
      'opens the first meeting; the tab stays when choosing another',
      (tester) async {
        server = await openPage(tester, textScale: 1.5);
        expect(title('next'), findsOneWidget); // the room's title
        expect(
          find.text('20-Jun-2026, 02:30 PM – 04:00 PM IST · 3 of 7 joined'),
          findsOneWidget,
        );
        await tap(tester, find.text('All meetings'));
        await tap(tester, find.byType(MeetingPicker));
        expect(find.text('LIVE NOW'), findsOneWidget);
        expect(find.text('PAST MEETINGS'), findsOneWidget);
        await tap(tester, title('live'));
        expect(title('live'), findsOneWidget);
        await tap(tester, find.byType(MeetingPicker));
        expect(find.text('LIVE NOW'), findsOneWidget); // still "All meetings"
        await close(tester);
      },
    );

    testWidgets('cancels a meeting after asking', (tester) async {
      server = await openPage(tester);
      await tap(tester, find.widgetWithText(AppButton, 'Cancel'));
      await tap(tester, find.text('Keep meeting'));
      expect(server.writes, isEmpty);
      await tap(tester, find.widgetWithText(AppButton, 'Cancel'));
      await tap(tester, find.text('Cancel meeting'));
      expect(server.writes.single.url.path, '/api/meetings/next/cancel');
      expect(server.writes.single.body, '');
      expect(
        find.text('Meeting cancelled. Everyone invited was told.'),
        findsOneWidget,
      );
      await close(tester);
    });

    testWidgets('adds a person who is not invited yet', (tester) async {
      server = await openPage(tester, textScale: 1.5);
      await tap(tester, find.widgetWithText(AppButton, 'People'));
      expect(find.textContaining('1 of 2 joined'), findsOneWidget);
      expect(find.text('Guest Test (guest)'), findsOneWidget);
      await tap(tester, find.text('Add a person…'));
      expect(find.text('Asha Test'), findsOneWidget); // only in the list
      await tap(tester, find.text('Binod Test'));
      await tap(tester, find.widgetWithText(AppButton, 'Add'));
      expect(lastBody(), {
        'add': ['u2'],
      });
      expect(find.text('Added. They got the invitation.'), findsOneWidget);
      expect(
        find.text('The calendar event was not updated: quota'),
        findsOneWidget,
      );
      await close(tester);
    });

    testWidgets('schedules a Zoom meeting with a team and a guest', (
      tester,
    ) async {
      server = await openPage(tester, textScale: 1.5);
      await tap(tester, find.text('Schedule'));
      await tap(tester, find.text('Schedule for later'));
      expect(find.text('Title is required.'), findsOneWidget);
      expect(find.text('Add at least one member or guest.'), findsOneWidget);
      expect(server.writes, isEmpty);

      await type(tester, find.byType(TextField).first, 'TEST- form');
      await tap(tester, find.text('No team (pick people below)'));
      await tap(tester, find.text('Flood team'));
      expect(find.text('2 members of Flood team selected.'), findsOneWidget);
      expect(find.text('2 selected (1 not in this list)'), findsOneWidget);
      expect(find.text('Add at least one member or guest.'), findsNothing);

      final email = find.widgetWithText(AppTextInput, 'guest@example.com');
      await tester.ensureVisible(email);
      await type(tester, email, 'Guest@Example.com');
      await tap(tester, find.text('Add guest'));
      expect(find.text('guest@example.com'), findsWidgets);

      await tap(tester, find.text('No video link'));
      await tap(tester, find.text('Zoom'));
      expect(
        find.text(
          'A Zoom meeting will be created automatically '
          '(host: zoom@example.com).',
        ),
        findsOneWidget,
      );

      // The server's word for the start time finds its field
      server.onWrite = (_) => FakeServer.error(
        400,
        'Invalid',
        fields: {'startAt': 'Start is in the past.'},
      );
      await tap(tester, find.text('Schedule for later'));
      expect(find.text('Start is in the past.'), findsOneWidget);

      server.onWrite = null;
      await tap(tester, find.text('Schedule for later'));
      expect(server.writes.last.method, 'POST');
      final body = lastBody();
      expect(body['title'], 'TEST- form');
      expect(body['memberIds'], ['u1', 'u8']);
      expect(body['guests'], [
        {'email': 'guest@example.com', 'name': null, 'mobile': null},
      ]);
      expect(
        (body['stateId'], body['disasterTypeId'], body['teamId']),
        ('s1', 'd1', 't2'),
      );
      expect((body['videoProvider'], body['videoLink']), ('ZOOM', null));
      expect((body['incidentId'], body['startNow']), ('i1', false));
      expect(
        find.text('Meeting scheduled. 2 people notified in SAHAYAK.'),
        findsOneWidget,
      );
      // The new meeting is open; the list does not have it yet, so the chooser adds it
      expect(title('new'), findsNWidgets(2));
      await close(tester);
    });

    testWidgets('New emergency meeting starts at once', (tester) async {
      server = await openPage(tester);
      await tap(tester, find.text('New emergency meeting'));
      expect(find.text('Start date'), findsNothing);
      await type(tester, find.byType(TextField).first, 'TEST- now');
      await tap(tester, find.text('Show users from all states'));
      final list = find.byType(UserPicker);
      await type(
        tester,
        find.descendant(of: list, matching: find.byType(TextField)),
        'u9@example',
      );
      await tap(
        tester,
        find.descendant(of: list, matching: find.text('Other State Test')),
      );
      await tap(tester, find.text('Start now and notify everyone'));
      expect(lastBody()['startNow'], true);
      expect(lastBody()['memberIds'], ['u9']);
      expect(find.textContaining('Meeting started. 2 people'), findsOneWidget);
      await close(tester);
    });

    testWidgets('edits everything it does not change back unchanged', (
      tester,
    ) async {
      server = await openPage(tester);
      await tap(tester, find.widgetWithText(AppButton, 'Edit'));
      expect(find.textContaining('Change "TEST- review".'), findsOneWidget);
      expect(find.text('Start now'), findsNothing);
      expect(find.text('Old type (disabled)'), findsOneWidget);
      expect(
        find.textContaining('Created automatically (account: meet@'),
        findsOneWidget,
      );

      // Another provider drops the link; the saved one brings it back
      await tap(tester, find.text('Google Meet'));
      await tap(tester, find.text('Zoom'));
      expect(find.text(meetingDetail['videoLink']! as String), findsNothing);
      await tap(tester, find.text('Zoom'));
      await tap(tester, find.text('Google Meet'));
      expect(find.text(meetingDetail['videoLink']! as String), findsOneWidget);

      // Without a link no provider is needed
      await tap(tester, find.text('Google Meet'));
      await tap(tester, find.text('No video link'));
      expect(find.text(meetingDetail['videoLink']! as String), findsNothing);
      expect(find.text('Select the provider.'), findsNothing);
      await tap(tester, find.text('No video link'));
      await tap(tester, find.text('Google Meet'));

      await tap(tester, find.text('Save'));
      expect(server.writes.single.method, 'PATCH');
      expect(lastBody(), {
        'title': 'TEST- review',
        'stateId': 's1',
        'disasterTypeId': 'd9',
        'teamId': null,
        'startAt': meetingDetail['startAt'],
        'endAt': meetingDetail['endAt'],
        'memberIds': ['u1'],
        'guests': [
          {'email': 'guest@example.com', 'name': null, 'mobile': null},
        ],
        'notifyEmail': true,
        'notifySms': true,
        'notifyWhatsapp': false,
        'videoProvider': 'GOOGLE_MEET',
        'videoLink': meetingDetail['videoLink'],
        'incidentId': 'i1',
        'editorUserId': 'u1',
        'startNow': false,
      });
      expect(find.textContaining('Meeting updated.'), findsOneWidget);
      await close(tester);
    });
  });
}
