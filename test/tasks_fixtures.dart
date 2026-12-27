// Invented tasks in the shapes of the real server.

Map<String, dynamic> taskJson({
  String id = 'k1',
  String? code,
  String status = 'NEW',
  required DateTime dueAt,
  DateTime? doneAt,
  String owner = 'o1',
}) => {
  'id': id,
  'code': code ?? 'T-000${id.substring(1)}',
  'title': 'TEST- Send boats and drinking water to the relief camp $id',
  'status': status,
  'source': 'WAR_ROOM',
  'escalationCount': 2,
  'dueAt': dueAt.toIso8601String(),
  'doneAt': doneAt?.toIso8601String(),
  'acknowledgedAt': null,
  'blockedReason': status == 'BLOCKED' ? 'No boats left' : null,
  'district': {'id': 'd1', 'name': 'Test District'},
  'department': {'id': 'p1', 'name': 'Test Department of Many Words'},
  'owner': {
    'id': owner,
    'name': 'Test Owner $owner',
    'designation': 'Nodal Officer',
    'department': 'Test Department of Many Words',
    'mobile': '+91 90••• ••000',
  },
  'fileCount': 1,
  'createdAt': '2026-06-20T10:00:00.000Z',
};

Map<String, dynamic> taskDetailJson(
  Map<String, dynamic> card, {
  List<String> next = const [],
  List<String> back = const [],
}) => {
  ...card,
  'description': 'First line\nSecond line',
  'doneNote': card['status'] == 'DONE' ? 'Delivered' : null,
  'incident': {
    'id': 'i1',
    'code': 'AS-FLD-26-01',
    'name': 'TEST- Flood',
    'stateId': 's1',
  },
  'createdBy': 'Test Officer',
  'sourceMeeting': {'id': 'm1', 'title': 'TEST- Morning meeting'},
  'ladder': [
    {
      'step': 2,
      'label': 'SMS (not acknowledged)',
      'at': '2026-06-20T10:15:00.000Z',
      'detail': 'SMS sent',
    },
    {
      'step': 1,
      'label': 'App notification and email to the owner',
      'at': '2026-06-20T10:00:00.000Z',
      'detail': null,
    },
  ],
  'events': [
    {
      'id': 'e1',
      'type': 'CREATED',
      'channel': 'CONSOLE',
      'text': 'Test Officer created it.',
      'actorName': null,
      'at': '2026-06-20T10:00:00.000Z',
    },
  ],
  'files': [
    {
      'id': 'f1',
      'originalName': 'TEST- a plan with a rather long file name.pdf',
      'sizeBytes': 12000,
      'mimeType': 'application/pdf',
    },
  ],
  'comments': [
    {
      'id': 'c1',
      'author': 'Test Owner o1',
      'byOwner': true,
      'text': 'On the way',
      'at': '2026-06-20T10:30:00.000Z',
    },
  ],
  'nextStatuses': next,
  'backStatuses': back,
  'can': {'edit': true, 'remind': true, 'comment': true},
};
