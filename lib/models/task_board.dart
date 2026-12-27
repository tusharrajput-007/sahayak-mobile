import 'package:sahayak_mobile/models/task_card.dart';

/// The tasks of one operation center (GET /tasks), by deadline.
class TaskBoard {
  final String incidentId;
  final String incidentTitle; // "AS-FLD-26-03 · Flood, Dhemaji"
  final String stateId;
  final List<TaskCard> tasks;
  final bool canCreate;
  final bool canEdit;

  TaskBoard.fromJson(Map<String, dynamic> json)
    : incidentId = json['incident']['id'],
      incidentTitle = incidentTitleOf(json['incident']),
      stateId = json['incident']['stateId'],
      tasks = [for (final item in json['tasks']) TaskCard.fromJson(item)],
      canCreate = json['can']['create'],
      canEdit = json['can']['edit'];
}
