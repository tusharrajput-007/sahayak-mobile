import 'package:sahayak_mobile/utils/format.dart';

const kIncidentStatusLabels = {
  'AWAITING_APPROVAL': 'AWAITING APPROVAL',
  'OPEN': 'ACTIVE',
  'CLOSED': 'CLOSED',
  'CANCELLED': 'CANCELLED',
};

/// "LEVEL 3 · ACTIVE"
String levelBadgeText(int level, String status) =>
    'LEVEL $level · ${kIncidentStatusLabels[status] ?? status}';

/// Calendar days in India since the opening; the opening day is Day 1.
int incidentDay(DateTime openedAt, {DateTime? now}) {
  int dayNumber(DateTime moment) =>
      toIst(moment).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
  final day = dayNumber(now ?? DateTime.now()) - dayNumber(openedAt) + 1;
  return day < 1 ? 1 : day;
}

/// An operation center in the header's switcher ("incident" in the API).
class Incident {
  final String id;
  final String code;
  final String name;
  final String stateId;
  final String stateName;
  final String disasterTypeId;
  final int level;
  final String status;
  final DateTime? openedAt;

  Incident.fromJson(Map<String, dynamic> json)
    : id = json['id'],
      code = json['code'],
      name = json['name'],
      stateId = json['stateId'],
      stateName = json['stateName'],
      disasterTypeId = json['disasterTypeId'],
      level = json['level'],
      status = json['status'],
      openedAt = DateTime.tryParse(json['openedAt'] ?? '');

  String get dayText =>
      openedAt == null ? 'Not opened yet' : 'Day ${incidentDay(openedAt!)}';
}
