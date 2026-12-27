import 'package:sahayak_mobile/components/badges.dart';
import 'package:sahayak_mobile/models/task_card.dart';

DateTime? _date(String? iso) => DateTime.tryParse(iso ?? '');

/// Everything the War Room shows (GET /war-room).
class WarRoom {
  /// Null = "No active incident".
  final WarRoomIncident? incident;
  final WarRoomNumbers? numbers;

  /// Only while the operation center's first meeting is live.
  final EmergencyCall? emergencyCall;
  final List<WarRoomDistrict> districts;
  final List<AttentionItem> attention;
  final List<FeedEvent> feed;

  /// Only when there is no incident.
  final List<PastIncident> pastIncidents;

  /// Null for users who may not see help requests.
  final WarRoomHelp? helpRequests;
  final WarRoomCan can;

  WarRoom.fromJson(Map<String, dynamic> json)
    : incident = json['incident'] == null
          ? null
          : WarRoomIncident.fromJson(json['incident']),
      numbers = json['numbers'] == null
          ? null
          : WarRoomNumbers.fromJson(json['numbers']),
      emergencyCall = json['emergencyCall'] == null
          ? null
          : EmergencyCall.fromJson(json['emergencyCall']),
      districts = [
        for (final item in json['districts']) WarRoomDistrict.fromJson(item),
      ],
      attention = [
        for (final item in json['attention']) AttentionItem.fromJson(item),
      ],
      feed = [for (final item in json['feed']) FeedEvent.fromJson(item)],
      pastIncidents = [
        for (final item in json['pastIncidents']) PastIncident.fromJson(item),
      ],
      helpRequests = json['helpRequests'] == null
          ? null
          : WarRoomHelp.fromJson(json['helpRequests']),
      can = WarRoomCan.fromJson(json['can']);
}

class WarRoomIncident {
  final String id;
  final String? code;
  final String name;
  final String stateName;
  final String disasterName;
  final int level;
  final String status;
  final DateTime? openedAt;
  final String? openedByName;
  final String? approvedByName;
  final DateTime? closedAt;
  final String? closedByName;
  final String? closeReason;

  WarRoomIncident.fromJson(Map<String, dynamic> json)
    : id = json['id'],
      code = json['code'],
      name = json['name'],
      stateName = json['stateName'],
      disasterName = json['disasterName'],
      level = json['level'],
      status = json['status'],
      openedAt = _date(json['openedAt']),
      openedByName = json['openedByName'],
      approvedByName = json['approvedByName'],
      closedAt = _date(json['closedAt']),
      closedByName = json['closedByName'],
      closeReason = json['closeReason'];
}

/// What the user may do in this operation center.
class WarRoomCan {
  final bool openIncident;
  final bool createMeeting;
  final bool remind;
  final bool recall;
  final bool close;
  final bool rename;

  WarRoomCan.fromJson(Map<String, dynamic> json)
    : openIncident = json['openIncident'],
      createMeeting = json['createMeeting'],
      remind = json['remind'],
      recall = json['recall'],
      close = json['close'],
      rename = json['rename'];
}

/// The key numbers of the whole operation center, or of one district.
class WarRoomNumbers {
  final String? districtId;
  final int tasksOpen;
  final int tasksTotal;
  final int tasksOverdue;
  final int tasksEscalated;

  /// Null for users who may not see help requests.
  final ({int open, int critical})? help;

  /// Districts, or the villages of one district; null = no reports yet.
  final num? areasAffected;

  /// Null for users who may not see situation reports.
  final WarRoomImpact? impact;

  WarRoomNumbers.fromJson(Map<String, dynamic> json)
    : districtId = json['districtId'],
      tasksOpen = json['tasksOpen'],
      tasksTotal = json['tasksTotal'],
      tasksOverdue = json['tasksOverdue'],
      tasksEscalated = json['tasksEscalated'],
      help = json['help'] == null
          ? null
          : (open: json['help']['open'], critical: json['help']['critical']),
      areasAffected = json['areasAffected'],
      impact = json['impact'] == null
          ? null
          : WarRoomImpact.fromJson(json['impact']);
}

/// Figures of the approved situation reports; null = nothing reported yet.
class WarRoomImpact {
  final num? populationAffected;
  final num? peopleInCamps;
  final num? reliefCamps;
  final num? livesLost;
  final num? missing;
  final num? housesDamaged;

  WarRoomImpact.fromJson(Map<String, dynamic> json)
    : populationAffected = json['populationAffected'],
      peopleInCamps = json['peopleInCamps'],
      reliefCamps = json['reliefCamps'],
      livesLost = json['livesLost'],
      missing = json['missing'],
      housesDamaged = json['housesDamaged'];
}

class EmergencyCall {
  final String meetingId;
  final int joined;
  final int notified;

  EmergencyCall.fromJson(Map<String, dynamic> json)
    : meetingId = json['meetingId'],
      joined = json['joined'],
      notified = json['notified'];
}

class WarRoomDistrict {
  final String id;
  final String name;
  final double? lat;
  final double? lon;
  final bool affected;
  final int openTasks;
  final int overdueTasks;

  WarRoomDistrict.fromJson(Map<String, dynamic> json)
    : id = json['id'],
      name = json['name'],
      lat = (json['lat'] as num?)?.toDouble(),
      lon = (json['lon'] as num?)?.toDouble(),
      affected = json['affected'],
      openTasks = json['openTasks'],
      overdueTasks = json['overdueTasks'];

  bool get hasPosition => lat != null && lon != null;

  /// "Affected · 4 open tasks · 1 past deadline"
  String get summary => [
    if (affected) 'Affected',
    '$openTasks open ${openTasks == 1 ? 'task' : 'tasks'}',
    if (overdueTasks > 0) '$overdueTasks past deadline',
  ].join(' · ');
}

/// One entry of "Needs your attention". The server writes all its texts.
class AttentionItem {
  final String key;
  final String kind;
  final String typeLabel;
  final String title;
  final String detail;
  final String belongsTo;
  final String? openHref;

  /// link, remind, recall or sitrep-remind.
  final String actionType;
  final String actionLabel;

  /// The page of a link, else the id of the task, incident or report cycle to remind.
  final String actionTarget;

  AttentionItem.fromJson(Map<String, dynamic> json)
    : key = json['key'],
      kind = json['kind'],
      typeLabel = json['typeLabel'],
      title = json['title'],
      detail = json['detail'],
      belongsTo = json['belongsTo'],
      openHref = json['openHref'],
      actionType = json['action']['type'],
      actionLabel = json['action']['label'],
      actionTarget =
          json['action']['href'] ??
          json['action']['taskId'] ??
          json['action']['incidentId'] ??
          json['action']['cycleId'];
}

class FeedEvent {
  final String id;
  final String source;
  final String text;
  final DateTime at;
  final String? href;

  FeedEvent.fromJson(Map<String, dynamic> json)
    : id = json['id'],
      source = json['source'],
      text = json['text'],
      at = DateTime.parse(json['at']),
      href = json['href'];
}

class PastIncident {
  final String id;
  final String? code;
  final String name;
  final String stateName;
  final String disasterName;
  final int level;
  final String status;

  /// The opening day, or the day it was asked for when it never opened.
  final DateTime date;

  PastIncident.fromJson(Map<String, dynamic> json)
    : id = json['id'],
      code = json['code'],
      name = json['name'],
      stateName = json['stateName'],
      disasterName = json['disasterName'],
      level = json['level'],
      status = json['status'],
      date = DateTime.parse(json['openedAt'] ?? json['createdAt']);
}

class WarRoomHelp {
  final int open;
  final int critical;
  final List<HelpRequest> top;

  WarRoomHelp.fromJson(Map<String, dynamic> json)
    : open = json['open'],
      critical = json['critical'],
      top = [for (final item in json['top']) HelpRequest.fromJson(item)];
}

class HelpRequest {
  final String id;
  final String code;
  final num score;
  final String tone; // red, orange or normal
  final String needLine;
  final String locationText;

  HelpRequest.fromJson(Map<String, dynamic> json)
    : id = json['id'],
      code = json['code'],
      score = json['score'],
      tone = json['tone'],
      needLine = json['needLine'],
      locationText = json['locationText'];
}

/// One district with its open tasks (GET /war-room/districts/:id).
class DistrictDetails {
  final WarRoomDistrict district;
  final List<TaskCard> tasks;
  final int overdue;
  final ({String text, Tone tone, String href})? sitrep;
  final bool canAssign;

  DistrictDetails.fromJson(Map<String, dynamic> json)
    : district = WarRoomDistrict.fromJson(json['district']),
      tasks = [for (final item in json['tasks']) TaskCard.fromJson(item)],
      overdue = json['overdue'],
      sitrep = json['sitrep'] == null
          ? null
          : (
              text: json['sitrep']['text'],
              tone: Tone.values.byName(json['sitrep']['tone']),
              href: json['sitrep']['href'],
            ),
      canAssign = json['canAssign'];
}

/// What is still open before an operation center is closed.
class CloseCheck {
  final int liveMeetings;
  final int scheduledMeetings;
  final int openTasks;

  CloseCheck.fromJson(Map<String, dynamic> json)
    : liveMeetings = json['liveMeetings'],
      scheduledMeetings = json['scheduledMeetings'],
      openTasks = json['openTasks'];

  bool get anyOpen => liveMeetings + scheduledMeetings + openTasks > 0;

  /// The points of the warning.
  List<String> get warnings => [
    if (liveMeetings == 1)
      '1 meeting is still going on. Closing ends it for everyone, including the video call.'
    else if (liveMeetings > 1)
      '$liveMeetings meetings are still going on. Closing ends them for everyone, including the video call.',
    if (scheduledMeetings == 1)
      '1 meeting is scheduled for later. It is not cancelled automatically.'
    else if (scheduledMeetings > 1)
      '$scheduledMeetings meetings are scheduled for later. They are not cancelled automatically.',
    if (openTasks == 1)
      '1 task is not done yet. It stays open after closing: reminders continue until the owner marks it done.'
    else if (openTasks > 1)
      '$openTasks tasks are not done yet. They stay open after closing: reminders continue until the owner marks them done.',
  ];
}

/// Where a one-time code went (masked) and when the next one may be asked for.
class SentCode {
  final String email;
  final String mobile;
  final DateTime resendAt;

  SentCode.fromJson(Map<String, dynamic> json)
    : email = json['email'],
      mobile = json['mobile'],
      resendAt = DateTime.parse(json['resendAt']);
}
