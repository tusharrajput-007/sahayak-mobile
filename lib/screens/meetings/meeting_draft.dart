import 'package:sahayak_mobile/models/incident.dart';
import 'package:sahayak_mobile/models/meeting.dart';
import 'package:sahayak_mobile/screens/meetings/meetings_constants.dart';
import 'package:sahayak_mobile/utils/email_rule.dart';
import 'package:sahayak_mobile/utils/format.dart';

/// The values and rules of the meeting form. Days are 'yyyy-MM-dd' and times 'HH:mm', in IST.
class MeetingDraft {
  /// The meeting being edited; null for a new one.
  final MeetingDetail? record;

  bool startNow;
  String startDate = '';
  String startTime = '';
  String endTime = '';
  String endDate = '';
  String title;
  String? incidentId;
  String? stateId;
  String? disasterTypeId;
  String? teamId;
  Set<String> memberIds; // keeps the order of choosing
  List<Guest> guests;
  String? editorUserId;
  bool notifyEmail = true;
  bool notifySms = true;
  bool notifyWhatsapp = false;
  String? videoProvider;
  String videoLink;

  /// Starts at the next whole hour and lasts one hour.
  MeetingDraft.create({
    Incident? incident,
    this.startNow = false,
    DateTime? now,
  }) : record = null,
       title = '',
       incidentId = incident?.id,
       stateId = incident?.stateId,
       disasterTypeId = incident?.disasterTypeId,
       memberIds = {},
       guests = [],
       videoLink = '' {
    final nextHour = toIst(now ?? DateTime.now()).add(const Duration(hours: 1));
    startDate = isoDay(nextHour);
    startTime = '${'${nextHour.hour}'.padLeft(2, '0')}:00';
    _setEnd(_start.add(_defaultDuration));
  }

  MeetingDraft.edit(MeetingDetail record)
    : record = record, // ignore: prefer_initializing_formals
      startNow = false,
      title = record.title,
      incidentId = record.incident?.id,
      stateId = record.state.id,
      disasterTypeId = record.disasterType.id,
      teamId = record.team?.id,
      memberIds = {for (final member in record.members) member.id},
      guests = [...record.guests],
      editorUserId = record.editor?.id,
      videoProvider = record.videoProvider,
      videoLink = record.videoLink ?? '' {
    final start = istParts(record.startAt);
    startDate = start.day;
    startTime = start.time;
    _setEnd(record.endAt);
  }

  /// Everything a person can change, to see whether something did.
  List<Object?> get values => [
    startNow,
    startDate,
    startTime,
    endDate,
    endTime,
    title.trim(),
    incidentId,
    stateId,
    disasterTypeId,
    teamId,
    editorUserId,
    notifyEmail,
    notifySms,
    notifyWhatsapp,
    videoProvider,
    videoLink.trim(),
    (memberIds.toList()..sort()).join(','),
    for (final guest in guests) '${guest.toJson()}',
  ];

  static const _defaultDuration = Duration(minutes: kDefaultMeetingMinutes);

  DateTime get _start => istToUtc(startDate, startTime);
  DateTime get _end => istToUtc(endDate, endTime);

  void _setEnd(DateTime end) {
    final parts = istParts(end);
    endDate = parts.day;
    endTime = parts.time;
  }

  /// How long the meeting lasts, or an hour when the end is not after the start.
  Duration get _duration {
    final duration = _end.difference(_start);
    return duration > Duration.zero ? duration : _defaultDuration;
  }

  /// Moves the start; the end follows, so the meeting stays as long as it was.
  void moveStart({String? date, String? time}) {
    final duration = _duration;
    startDate = date ?? startDate;
    startTime = time ?? startTime;
    _setEnd(_start.add(duration));
  }

  /// Days from the start date to the end date.
  int get endDayOffset =>
      DateTime.parse('${endDate}T00:00Z')
          .difference(DateTime.parse('${startDate}T00:00Z'))
          .inDays;

  /// The state and the type of disaster follow the operation center.
  void chooseIncident(String? id, List<Incident> incidents) {
    incidentId = id;
    final incident = incidents.where((i) => i.id == id).firstOrNull;
    if (incident == null) return;
    stateId = incident.stateId;
    disasterTypeId = incident.disasterTypeId;
  }

  // Rules: the message, or null when all is well

  // With "Start now" the times are hidden and only their duration counts
  String? endError() =>
      startNow || _end.isAfter(_start) ? null : 'End must be after start.';

  String? titleError() => title.trim().isEmpty ? 'Title is required.' : null;

  String? membersError() => memberIds.isEmpty && guests.isEmpty
      ? 'Add at least one member or guest.'
      : null;

  String? providerError() =>
      videoLink.trim().isNotEmpty && videoProvider == null
      ? 'Select the provider.'
      : null;

  static final _httpsLink = RegExp(r'^https://[^\s/?#]+\S*$');

  /// [isAutomatic]: SAHAYAK creates the link of the chosen provider.
  String? linkError({required bool isAutomatic}) {
    final link = videoLink.trim();
    if (link.isEmpty) {
      return videoProvider == null || isAutomatic
          ? null
          : 'Enter the meeting link.';
    }
    return link.length <= 500 && _httpsLink.hasMatch(link)
        ? null
        : 'Enter a valid https:// link.';
  }

  /// The body of POST and PATCH /meetings.
  Map<String, dynamic> toJson({required bool whatsappEnabled}) => {
    'title': title.trim(),
    'stateId': stateId,
    'disasterTypeId': disasterTypeId,
    'teamId': teamId,
    'startAt': _start.toIso8601String(),
    'endAt': (startNow ? _start.add(_duration) : _end).toIso8601String(),
    'memberIds': [...memberIds],
    'guests': [for (final guest in guests) guest.toJson()],
    'notifyEmail': notifyEmail,
    'notifySms': notifySms,
    'notifyWhatsapp': whatsappEnabled && notifyWhatsapp,
    'videoProvider': videoProvider,
    'videoLink': videoLink.trim().isEmpty ? null : videoLink.trim(),
    'incidentId': incidentId,
    'editorUserId': editorUserId,
    'startNow': startNow,
  };
}

final _mobile = RegExp(r'^[6-9]\d{9}$');

/// Checks a guest typed into the form: the guest, or the first error.
({Guest? guest, String? error}) parseGuest(
  String email,
  String name,
  String mobile,
  List<Guest> others,
) {
  email = email.trim().toLowerCase();
  name = name.trim();
  mobile = mobile.trim();
  final error = switch (null) {
    _ when emailError(email) != null => emailError(email),
    _ when name.length > 150 => 'Name must be at most 150 characters.',
    _ when mobile.isNotEmpty && !_mobile.hasMatch(mobile) =>
      'Enter a 10-digit mobile number starting with 6, 7, 8 or 9.',
    _ when others.any((g) => g.email == email) => '$email is already added.',
    _ => null,
  };
  if (error != null) return (guest: null, error: error);
  return (
    guest: Guest(
      email,
      name: name.isEmpty ? null : name,
      mobile: mobile.isEmpty ? null : mobile,
    ),
    error: null,
  );
}
