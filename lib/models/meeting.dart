import 'package:sahayak_mobile/models/ref.dart';
import 'package:sahayak_mobile/models/suggestion.dart';
import 'package:sahayak_mobile/models/transcript.dart';

/// A row of the meeting chooser (GET /meetings/board).
class MeetingListItem {
  final String id;
  final String title;
  final String status; // a key of kMeetingStatusLabels
  final DateTime startAt;
  final DateTime endAt;
  final DateTime? startedAt;
  final DateTime? endedAt;
  final int attendees;
  final int joined;

  MeetingListItem.fromJson(Map<String, dynamic> json)
    : id = json['id'],
      title = json['title'],
      status = json['status'],
      startAt = DateTime.parse(json['startAt']),
      endAt = DateTime.parse(json['endAt']),
      startedAt = DateTime.tryParse(json['startedAt'] ?? ''),
      endedAt = DateTime.tryParse(json['endedAt'] ?? ''),
      attendees = json['attendees'],
      joined = json['joined'];

  bool get isLive => status == 'LIVE';

  bool get isScheduled => status == 'SCHEDULED';

  /// Completed, cancelled or not held.
  bool get isOver => !isLive && !isScheduled;
}

/// The open meeting with everything its page shows (GET /meetings/:id/room).
class MeetingRoom {
  final MeetingListItem meeting;

  /// "AS-FLD-26-01 · Flood, Dhemaji · Assam · Flood"
  final String subtitle;
  final String stateId;
  final String? videoProvider; // a key of kVideoProviders
  final String? videoLink;

  /// E.g. the call could not be ended.
  final String? videoSyncError;

  final String botStatus; // a key of kBotStatusLabels
  final String? botError;
  final bool botAvailable;

  /// The note-taker can join the call of [videoLink].
  final bool botLinkOk;

  final String? transcriptSource; // a key of kTranscriptSourceLabels
  final List<TranscriptLine> transcript;

  /// Sentences that are still being spoken.
  final List<TranscriptDraft> drafts;

  /// Codes of the languages the transcript can be shown in.
  final List<String> transcriptLanguages;
  final bool isTranslating;

  final Ref? editor;
  final String? drafter; // AI, DEMO or null
  final String? aiError;

  /// Waiting for the editor.
  final List<Suggestion> suggestions;
  final int rejectedCount;
  final List<Suggestion> decisions;
  final List<Suggestion> actions;
  final DateTime? sharedAt;

  /// The operation center's district when it covers only one.
  final String? incidentDistrictId;

  final List<Invitee> invitees;

  /// Why this user cannot approve suggestions or make tasks; null when they can.
  final String? reviewReason;
  final String? convertReason;

  /// What this user may do now, decided by the server, e.g. 'edit', 'cancel', 'invite'.
  final Map<String, bool> _can;

  MeetingRoom.fromJson(Map<String, dynamic> json)
    : meeting = MeetingListItem.fromJson(json['meeting']),
      subtitle = [
        ?json['meeting']['incident']?['code'],
        ?json['meeting']['incident']?['name'],
        json['meeting']['state']['name'],
        json['meeting']['disasterType']['name'],
      ].join(' · '),
      stateId = json['meeting']['state']['id'],
      videoProvider = json['meeting']['videoProvider'],
      videoLink = json['meeting']['videoLink'],
      videoSyncError = json['meeting']['videoSyncError'],
      botStatus = json['meeting']['botStatus'],
      botError = json['meeting']['botError'],
      botAvailable = json['botAvailable'],
      botLinkOk = json['botLinkOk'],
      transcriptSource = json['meeting']['transcriptSource'],
      transcript = [
        for (final item in json['transcript']) TranscriptLine.fromJson(item),
      ],
      drafts = [
        for (final item in json['drafts']) TranscriptDraft.fromJson(item),
      ],
      transcriptLanguages = List<String>.from(json['transcriptLanguages']),
      isTranslating = json['translating'],
      editor = refOf(json['meeting']['editor']),
      drafter = json['drafter'],
      aiError = json['meeting']['aiError'],
      suggestions = _suggestionsOf(json['suggestions']),
      rejectedCount = json['rejected'],
      decisions = _suggestionsOf(json['minutes']['decisions']),
      actions = _suggestionsOf(json['minutes']['actions']),
      sharedAt = DateTime.tryParse(json['meeting']['momSentAt'] ?? ''),
      incidentDistrictId = json['meeting']['incidentDistrictId'],
      reviewReason = json['reasons']['review'],
      convertReason = json['reasons']['convert'],
      invitees = [for (final item in json['invitees']) Invitee.fromJson(item)],
      _can = Map<String, bool>.from(json['can']);

  bool can(String action) => _can[action] ?? false;

  static List<Suggestion> _suggestionsOf(List<dynamic> rows) => [
    for (final row in rows) Suggestion.fromJson(row),
  ];
}

class Invitee {
  final String? userId;
  final String name;
  final bool isGuest;
  final bool hasJoined;

  /// The note-taker sees them in the call right now.
  final bool isInCall;

  Invitee.fromJson(Map<String, dynamic> json)
    : userId = json['userId'],
      name = json['name'],
      isGuest = json['guest'],
      hasJoined = json['joined'],
      isInCall = json['inCall'];
}

/// A saved meeting as the edit form needs it (GET /meetings/:id).
class MeetingDetail {
  final String id;
  final String title;
  final DateTime startAt;
  final DateTime endAt;
  final Ref state;
  final Ref disasterType;
  final Ref? team;
  final Ref? incident;
  final Ref? editor;
  final List<Ref> members;
  final List<Guest> guests;
  final String? videoProvider; // a key of kVideoProviders
  final String? videoLink;

  /// The Google or Zoom account that owns the link; null for a pasted link.
  final String? videoAccount;

  MeetingDetail.fromJson(Map<String, dynamic> json)
    : id = json['id'],
      title = json['title'],
      startAt = DateTime.parse(json['startAt']),
      endAt = DateTime.parse(json['endAt']),
      state = refOf(json['state'])!,
      disasterType = refOf(json['disasterType'])!,
      team = refOf(json['team']),
      incident = json['incident'] == null
          ? null
          : (
              id: json['incident']['id'],
              name: [
                ?json['incident']['code'],
                json['incident']['name'],
              ].join(' · '),
            ),
      editor = refOf(json['editor']),
      members = [for (final item in json['attendees']) ?refOf(item['user'])],
      guests = [
        for (final item in json['attendees'])
          if (item['type'] == 'GUEST')
            Guest(
              item['guestEmail'],
              name: item['guestName'],
              mobile: item['guestMobile'],
            ),
      ],
      videoProvider = json['videoProvider'],
      videoLink = json['videoLink'],
      videoAccount = json['videoAccount'];
}

/// Someone invited without a SAHAYAK account.
class Guest {
  final String email;
  final String? name;
  final String? mobile;

  const Guest(this.email, {this.name, this.mobile});

  Map<String, dynamic> toJson() => {
    'email': email,
    'name': name,
    'mobile': mobile,
  };
}
