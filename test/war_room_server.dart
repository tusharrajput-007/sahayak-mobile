import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_test.dart';

/// Invented data in the shapes of the real server, for the tests of the War Room.
class WarRoomServer {
  bool hasIncident = true;
  bool isClosed = false;

  /// Adds operation center i2 to the header.
  bool hasSecond = false;

  /// The War Room answers only when this completes.
  Completer<void>? hold;
  int? refusal;
  Map<String, dynamic> closeCheck = {
    'liveMeetings': 1,
    'scheduledMeetings': 2,
    'openTasks': 4,
  };

  /// Answers of the next writes, by path; anything else succeeds.
  final failures = <String, http.Response>{};
  final requests = <http.Request>[];

  Iterable<http.Request> get writes => requests.where(
    (r) => r.method != 'GET' && r.url.path != '/api/auth/refresh',
  );

  Map<String, dynamic> bodyOf(String path) =>
      jsonDecode(writes.lastWhere((r) => r.url.path == '/api$path').body);

  int callsOf(String path) =>
      requests.where((r) => r.url.path == '/api$path').length;

  Future<http.Response> handle(http.Request request) async {
    requests.add(request);
    final path = request.url.path.replaceFirst('/api', '');
    final failure = failures.remove(path);
    if (failure != null) return failure;
    if (path == '/war-room') await hold?.future;
    if (path == '/war-room' && refusal != null) {
      return FakeServer.error(refusal!, 'Not yours.');
    }
    return FakeServer.json(switch (path) {
      '/auth/refresh' => {'accessToken': 't', 'user': _user},
      '/auth/me' => _user,
      '/auth/authenticator/setup' => {
        'key': 'ABCDEFGHIJKLMNOP',
        'uri': 'otpauth://totp/test',
      },
      '/console/frame' => _frame,
      '/war-room' => _warRoom(request.url.queryParameters['districtId']),
      '/war-room/districts/d1' || '/war-room/districts/d3' => _district,
      '/incidents/i1/close-check' => closeCheck,
      '/incidents/i1/close-otp' => {
        'email': 'u•••@example.com',
        'mobile': '+91 90••• ••000',
        'expiresAt': _in(const Duration(minutes: 5)),
        'resendAt': _in(const Duration(seconds: 30)),
      },
      '/incidents/i1/close' => {'status': 'CLOSED', 'meetingsEnded': 1},
      '/incidents/i1/recall' => {'called': 3, 'notSent': null},
      '/tasks/t1/remind' => {
        'owner': {'name': 'Test Owner'},
        'remindedVia': 'IN_APP+EMAIL',
        'notSent': 'SMS not sent: test number',
      },
      '/sitreps/cycles/c1/remind' => {
        'reminded': ['d1', 'd2'],
        'skipped': [],
        'noUser': [],
      },
      _ => {'ok': true},
    });
  }

  static String _in(Duration wait) =>
      DateTime.now().add(wait).toUtc().toIso8601String();

  Map<String, dynamic> get _frame => {
    'incidents': [
      for (final id in [if (hasIncident) 'i1', if (hasSecond) 'i2'])
        {
          'id': id,
          'code': 'AS-FLD-26-01',
          'name': 'TEST- Flood',
          'stateId': 's1',
          'stateName': 'Assam',
          'disasterTypeId': 'x1',
          'level': 2,
          'status': 'OPEN',
          'openedAt': '2026-06-20T10:00:00Z',
        },
    ],
    'badges': {'tasksOverdue': 1, 'meetingsLive': 1},
    'features': {'whatsapp': false, 'voice': false},
    'network': [],
  };

  Map<String, dynamic> _warRoom(String? districtId) => {
    'incident': !hasIncident
        ? null
        : {
            'id': 'i1',
            'code': 'AS-FLD-26-01',
            'name': 'TEST- Flood',
            'stateId': 's1',
            'stateName': 'Assam',
            'disasterName': 'Flood',
            'level': 2,
            'status': isClosed ? 'CLOSED' : 'OPEN',
            'openedAt': '2026-06-20T10:00:00Z',
            'openedByName': 'Test Officer',
            'approvedByName': 'Test Approver',
            'closedAt': isClosed ? '2026-06-22T04:00:00Z' : null,
            'closedByName': isClosed ? 'Test Officer' : null,
            'closeReason': isClosed ? 'Water receded.' : null,
          },
    'numbers': !hasIncident
        ? null
        : {
            'districtId': districtId,
            'tasksOpen': 4,
            'tasksTotal': 12,
            'tasksOverdue': 1,
            'tasksEscalated': 0,
            'help': {'open': 5, 'critical': 2},
            'areasAffected': districtId == null ? 3 : null,
            'impact': {
              'populationAffected': 162400,
              'peopleInCamps': 1200,
              'reliefCamps': 4,
              'livesLost': null,
              'missing': 0,
              'housesDamaged': 2353,
            },
          },
    'emergencyCall': hasIncident
        ? {'meetingId': 'm1', 'joined': 1, 'notified': 4}
        : null,
    'districts': !hasIncident
        ? []
        : [
            _place('d1', 'Dhemaji', 27.48, 94.58, tasks: 4, overdue: 1),
            _place('d2', 'Jorhat', 26.75, 94.2, tasks: 1),
            _place('d3', 'Majuli', null, null, tasks: 0),
            _place('d4', 'Dhubri', 26.02, 89.98),
            _place('d5', 'Cachar', 24.83, 92.78),
          ],
    'attention': [
      _item('OVERDUE_TASK', 'Overdue task', 'Send two boats is 2 h late', {
        'type': 'remind',
        'label': 'Send reminder',
        'taskId': 't1',
      }, '/tasks?incident=i1&task=t1'),
      _item('SITREP_LATE', 'SitRep', '2 districts are late', {
        'type': 'sitrep-remind',
        'label': 'Remind all',
        'cycleId': 'c1',
      }, '/sitreps'),
      _item('NOT_JOINED', 'Emergency call', '3 people have not joined', {
        'type': 'recall',
        'label': 'Send reminder',
        'incidentId': 'i1',
      }, '/meetings/m1'),
      _item('APPROVAL', 'Approval', 'An operation center waits for you', {
        'type': 'link',
        'label': 'Review',
        'href': '/operation-center/approvals/a1',
      }, null),
      _item('HELP_REQUEST', 'Critical help request', 'Assign a team to H-1', {
        'type': 'link',
        'label': 'Assign a team',
        'href': '/help-requests?request=h1',
      }, null),
    ],
    'attentionCount': 5,
    'feed': [
      _event('Activation', 'Operation center opened', null),
      _event('Meeting', 'Emergency call started', '/meetings/m1'),
      _event('Task', 'T-0001 Send two boats: Acknowledged', '/tasks'),
    ],
    'pastIncidents': hasIncident
        ? []
        : [
            {
              'id': 'p1',
              'code': null,
              'name': 'TEST- Old flood',
              'stateName': 'Assam',
              'disasterName': 'Flood',
              'level': 1,
              'status': 'CANCELLED',
              'openedAt': null,
              'createdAt': '2026-05-01T10:00:00Z',
            },
          ],
    'helpRequests': !hasIncident
        ? null
        : {
            'open': 5,
            'critical': 2,
            'top': [
              for (final (score, tone) in [
                (100, 'red'),
                (72, 'orange'),
                (30, 'normal'),
              ])
                {
                  'id': 'h$score',
                  'code': 'H-$score',
                  'score': score,
                  'tone': tone,
                  'needLine': 'Rescue: family of 5 on a roof',
                  'locationText': 'Jonai, Dhemaji',
                  'status': 'OPEN',
                },
            ],
          },
    'can': {
      'openIncident': true,
      'createTask': true,
      'createMeeting': !isClosed,
      'remind': true,
      'recall': true,
      'close': !isClosed,
      'rename': !isClosed,
    },
    'notJoinedMin': 10,
    'serverTime': '2026-06-22T04:00:00Z',
  };

  static Map<String, dynamic> _place(
    String id,
    String name,
    double? lat,
    double? lon, {
    int? tasks,
    int overdue = 0,
  }) => {
    'id': id,
    'name': name,
    'code': id,
    'lat': lat,
    'lon': lon,
    'affected': tasks != null,
    'openTasks': tasks ?? 0,
    'overdueTasks': overdue,
  };

  static Map<String, dynamic> _item(
    String kind,
    String typeLabel,
    String title,
    Map<String, dynamic> action,
    String? openHref,
  ) => {
    'key': kind,
    'kind': kind,
    'typeLabel': typeLabel,
    'title': title,
    'detail': 'T-0001 · Test Owner · Dhemaji',
    'action': action,
    'belongsTo': 'Duty Officer',
    'doneAt': null,
    'openHref': openHref,
  };

  static Map<String, dynamic> _event(
    String source,
    String text,
    String? href,
  ) => {
    'id': '$source$text',
    'type': source,
    'source': source,
    'text': text,
    'at': '2026-06-22T04:00:00Z',
    'actorName': null,
    'href': href,
  };

  static final _district = {
    'district': _place('d1', 'Dhemaji', 27.48, 94.58, tasks: 4, overdue: 1),
    'tasks': [
      {
        'id': 't1',
        'code': 'T-0001',
        'title': 'Send two boats',
        'status': 'ASSIGNED',
        'source': 'MANUAL',
        'escalationCount': 0,
        'dueAt': '2026-06-22T02:00:00Z',
        'doneAt': null,
        'blockedReason': null,
        'district': {'id': 'd1', 'name': 'Dhemaji'},
        'department': {'id': 'p1', 'name': 'SDRF'},
        'owner': {'id': 'o1', 'name': 'Test Owner', 'designation': null},
        'fileCount': 0,
      },
    ],
    'overdue': 1,
    'sitrep': {
      'text': '16:00 SitRep: Overdue 18 min',
      'tone': 'danger',
      'href': '/sitreps',
    },
    'canAssign': true,
  };

  static const _user = {
    'id': 'u1',
    'name': 'Test User',
    'email': 'user@example.com',
    'role': {'id': 'r1', 'name': 'Administrator'},
    'designation': null,
    'permissions': ['war-room:view', 'tasks:view', 'meetings:view'],
    'authenticatorSince': null,
  };
}
