import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/main.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/live_events.dart';
import 'package:sahayak_mobile/services/lookups.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_test.dart';

Map<String, dynamic> meetingItem(
  String id,
  String status, {
  String? startedAt,
}) => {
  'id': id,
  'title': 'TEST- $id with a title that is too long for one line',
  'status': status,
  'startAt': '2026-06-20T09:00:00.000Z',
  'endAt': '2026-06-20T10:30:00.000Z',
  'startedAt': startedAt,
  'endedAt': null,
  'incident': null,
  'attendees': 7,
  'joined': 3,
  'botStatus': 'NONE',
};

Map<String, dynamic> meetingRoom(
  String id, {
  String status = 'SCHEDULED',
  Map<String, dynamic> meeting = const {},
  Map<String, bool> can = const {},
  Map<String, dynamic> room = const {},
}) => {
  'meeting': {
    ...meetingItem(id, status),
    'state': {'id': 's1', 'name': 'Assam'},
    'disasterType': {'id': 'd1', 'name': 'Flood'},
    'videoProvider': null,
    'videoLink': null,
    'videoSyncError': null,
    'botError': null,
    'transcriptSource': null,
    'aiError': null,
    'editor': {'id': 'u0', 'name': 'Test User'},
    'momSentAt': null,
    'incidentDistrictId': null,
    ...meeting,
  },
  'transcript': [],
  'drafts': [],
  'minutes': {'decisions': [], 'actions': []},
  'suggestions': [],
  'rejected': 0,
  'drafter': 'AI',
  'botAvailable': true,
  'botLinkOk': false,
  'transcriptLanguages': ['en', 'hi', 'as', 'bn'],
  'translating': false,
  'reasons': {'review': null, 'convert': null},
  'invitees': [
    {
      'id': 'a1',
      'userId': 'u1',
      'name': 'Asha Test',
      'guest': false,
      'joined': true,
      'inCall': false,
    },
    {
      'id': 'a2',
      'userId': null,
      'name': 'Guest Test',
      'guest': true,
      'joined': false,
      'inCall': false,
    },
  ],
  'can': {
    'edit': status == 'SCHEDULED',
    'cancel': status == 'SCHEDULED',
    'invite': true,
    ...can,
  },
  ...room,
};

const meetingDetail = {
  'id': 'next',
  'title': 'TEST- review',
  'state': {'id': 's1', 'name': 'Assam'},
  'disasterType': {'id': 'd9', 'name': 'Old type'},
  'team': null,
  'startAt': '2026-06-20T18:00:00.000Z',
  'endAt': '2026-06-20T19:30:00.000Z',
  'videoProvider': 'GOOGLE_MEET',
  'videoLink': 'https://meet.google.com/abc-defg-hij',
  'videoAccount': 'meet@example.com',
  'incident': {'id': 'i1', 'code': 'AS-FLD-26-01', 'name': 'Old name'},
  'editor': {'id': 'u1', 'name': 'Asha Test'},
  'attendees': [
    {
      'id': 'a1',
      'type': 'MEMBER',
      'user': {'id': 'u1', 'name': 'Asha Test'},
    },
    {
      'id': 'a2',
      'type': 'GUEST',
      'user': null,
      'guestName': null,
      'guestEmail': 'guest@example.com',
      'guestMobile': null,
    },
  ],
};

const savedMeeting = {
  'id': 'new',
  'videoProvider': 'ZOOM',
  'videoFailed': null,
  'videoLeftover': null,
  'notified': {'people': 2, 'channels': <String>[]},
};

Map<String, dynamic> userRow(String id, String name) => {
  'id': id,
  'label': name,
  'name': name,
  'email': '$id@example.com',
  'designation': null,
  'department': null,
  'districtId': 'x-$id',
};

/// The answers of the server; every write is kept in [writes].
class MeetingsServer {
  final writes = <http.Request>[];
  http.Response? Function(http.Request request)? onWrite;

  /// The answer to GET /room, when it is not the plain scheduled meeting.
  Map<String, dynamic>? room;

  Future<http.Response> answer(http.Request request) async {
    final path = request.url.path.replaceFirst('/api', '');
    if (request.method != 'GET' && !path.startsWith('/auth/')) {
      writes.add(request);
      final custom = onWrite?.call(request);
      if (custom != null) return custom;
    }
    final byState = request.url.queryParameters['stateId'] != null;
    return switch (path) {
      '/auth/refresh' => FakeServer.json({
        'accessToken': 't',
        'user': {
          'id': 'u0',
          'name': 'Test User',
          'email': 'user@example.com',
          'role': {'id': 'r1', 'name': 'Administrator'},
          'designation': null,
          'permissions': ['war-room:view', 'meetings:view', 'meetings:create'],
          'authenticatorSince': null,
        },
      }, cookie: 'next'),
      '/console/frame' => FakeServer.json({
        'incidents': [
          {
            'id': 'i1',
            'code': 'AS-FLD-26-01',
            'name': 'TEST- flood',
            'stateId': 's1',
            'stateName': 'Assam',
            'disasterTypeId': 'd1',
            'level': 2,
            'status': 'OPEN',
            'openedAt': '2026-06-20T10:00:00Z',
          },
        ],
        'badges': {'tasksOverdue': 0, 'meetingsLive': 1},
        'features': {'whatsapp': false, 'voice': false},
        'network': [],
      }),
      '/meetings/board' => FakeServer.json({
        'rows': [
          if (request.url.queryParameters['incidentId'] == null)
            meetingItem('live', 'LIVE', startedAt: '2026-06-20T09:05:00.000Z'),
          meetingItem('next', 'SCHEDULED'),
          meetingItem('old', 'COMPLETED'),
        ],
      }),
      '/meetings' => FakeServer.json(savedMeeting, status: 201),
      '/meetings/next' => FakeServer.json(
        request.method == 'PATCH'
            ? {...savedMeeting, 'id': 'next'}
            : meetingDetail,
      ),
      '/meetings/editors' => FakeServer.json([
        {'id': 'u1', 'label': 'Asha Test'},
      ]),
      '/meetings/next/invitees' => FakeServer.json({
        'room': meetingRoom('next'),
        'notified': 1,
        'videoError': 'quota',
      }),
      '/meta/integrations' => FakeServer.json({
        'googleMeet': {'enabled': true, 'account': 'meet@example.com'},
        'zoom': {'enabled': true, 'account': 'zoom@example.com'},
      }),
      '/lookups/districts' => FakeServer.json([
        {'id': 'x1', 'label': 'Dhemaji'},
        {'id': 'x2', 'label': 'Majuli'},
      ]),
      '/lookups/states' => FakeServer.json([
        {'id': 's1', 'label': 'Assam'},
      ]),
      '/lookups/disaster-types' => FakeServer.json([
        {'id': 'd1', 'label': 'Flood'},
      ]),
      '/lookups/response-teams' => FakeServer.json([
        {'id': 't1', 'label': 'Other team', 'disasterTypeIds': []},
        {
          'id': 't2',
          'label': 'Flood team',
          'disasterTypeIds': ['d1'],
        },
      ]),
      '/response-teams/t2' => FakeServer.json({
        'name': 'Flood team',
        'members': [
          {'id': 'u1', 'name': 'Asha Test'},
          {'id': 'u8', 'name': 'Far Test'},
        ],
        'rules': [
          {
            'disasterType': {'id': 'd1'},
          },
        ],
      }),
      '/lookups/users' => FakeServer.json([
        userRow('u1', 'Asha Test'),
        {...userRow('u2', 'Binod Test'), 'districtId': 'x2'},
        if (!byState) userRow('u9', 'Other State Test'),
      ]),
      _ when path.endsWith('/room') => FakeServer.json(
        room ?? meetingRoom(path.split('/')[2]),
      ),
      _ => FakeServer.json({'ok': true}),
    };
  }
}

Map<String, dynamic> suggestion(
  String id, {
  String kind = 'ACTION',
  String status = 'PROPOSED',
  Map<String, dynamic> more = const {},
}) => {
  'id': id,
  'kind': kind,
  'text': 'TEST- $id',
  'owner': null,
  'ownerName': null,
  'district': null,
  'dueAt': null,
  'status': status,
  'origin': 'AI',
  'sourceSeqs': [1],
  'task': null,
  'conversionProblem': null,
  'pendingChange': null,
  ...more,
};

Map<String, dynamic> transcriptLine(
  int seq,
  String text, {
  Map<String, dynamic> more = const {},
}) => {
  'seq': seq,
  'speaker': 'Asha Test',
  'speakerUserId': 'u1',
  'language': 'en',
  'text': text,
  'rawText': null,
  'settled': true,
  'translations': <String, String>{},
  'spokenAt': '2026-06-20T09:00:05.000Z',
  ...more,
};

Future<void> pump(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> tap(WidgetTester tester, Finder target) async {
  if (target.hitTestable().evaluate().isEmpty) {
    // Into the middle: the header and the footer lie over the ends of the page
    await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
    await tester.pump();
  }
  if (target.hitTestable().evaluate().isEmpty) {
    await tester.pump(kToastDuration); // a toast lies over it
    await pump(tester);
  }
  await tester.tap(target);
  await pump(tester);
}

Future<void> type(WidgetTester tester, Finder field, String text) async {
  await tester.enterText(field, text);
  await pump(tester); // the page scrolls to the field
}

/// Opens Meetings from the menu, on a small phone.
Future<MeetingsServer> openPage(
  WidgetTester tester, {
  double textScale = 1,
  Map<String, dynamic>? room,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(360, 740);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  FlutterSecureStorage.setMockInitialValues({kRefreshCookieKey: 'saved'});
  SharedPreferences.setMockInitialValues({});
  clearLookups();
  final server = MeetingsServer()..room = room;
  api
    ..accessToken = null
    ..client = MockClient(server.answer);
  await tester.pumpWidget(
    SahayakApp(preferences: await SharedPreferences.getInstance()),
  );
  await pump(tester);
  await tap(tester, find.byTooltip('Toggle sidebar'));
  await tap(tester, find.text('Meetings'));
  await pump(tester);
  return server;
}

Future<void> close(WidgetTester tester) async {
  liveEvents.stop();
  await tester.pumpWidget(const SizedBox());
  await tester.pump(kStreamMaxBackoff * 2);
}
