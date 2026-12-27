import 'package:sahayak_mobile/models/task_card.dart';

/// The open card (GET /tasks/:id, and the answer of every change).
class TaskDetail extends TaskCard {
  final DateTime? acknowledgedAt;
  final String? description;
  final String? doneNote;
  final String incidentTitle; // "AS-FLD-26-03 · Flood, Dhemaji"
  final String stateId;
  final String? createdBy;

  /// The meeting the task came from.
  final ({String id, String title})? sourceMeeting;

  /// The reminders sent so far, newest first; empty for the task's owner.
  final List<LadderStep> ladder;
  final List<TaskEvent> events;
  final List<TaskFile> files;
  final List<TaskComment> comments;

  /// The statuses this user may move the task to, forward and back.
  final List<String> nextStatuses;
  final List<String> backStatuses;
  final bool canEdit;
  final bool canRemind;
  final bool canComment;

  TaskDetail.fromJson(super.json)
    : acknowledgedAt = DateTime.tryParse(json['acknowledgedAt'] ?? ''),
      description = json['description'],
      doneNote = json['doneNote'],
      incidentTitle = incidentTitleOf(json['incident']),
      stateId = json['incident']['stateId'],
      createdBy = json['createdBy'],
      sourceMeeting = json['sourceMeeting'] == null
          ? null
          : (
              id: json['sourceMeeting']['id'],
              title: json['sourceMeeting']['title'],
            ),
      ladder = [for (final item in json['ladder']) LadderStep.fromJson(item)],
      events = [for (final item in json['events']) TaskEvent.fromJson(item)],
      files = [for (final item in json['files']) TaskFile.fromJson(item)],
      comments = [
        for (final item in json['comments']) TaskComment.fromJson(item),
      ],
      nextStatuses = List<String>.from(json['nextStatuses']),
      backStatuses = List<String>.from(json['backStatuses']),
      canEdit = json['can']['edit'],
      canRemind = json['can']['remind'],
      canComment = json['can']['comment'],
      super.fromJson();
}

class LadderStep {
  final int step;
  final String label;
  final DateTime at;
  final String? detail;

  LadderStep.fromJson(Map<String, dynamic> json)
    : step = json['step'],
      label = json['label'],
      at = DateTime.parse(json['at']),
      detail = json['detail'];
}

class TaskEvent {
  final String text;
  final String? actorName; // null = the system
  final String? channel; // "IN_APP+EMAIL"
  final DateTime at;

  TaskEvent.fromJson(Map<String, dynamic> json)
    : text = json['text'],
      actorName = json['actorName'],
      channel = json['channel'],
      at = DateTime.parse(json['at']);
}

class TaskFile {
  final String id;
  final String name;
  final int sizeBytes;

  TaskFile.fromJson(Map<String, dynamic> json)
    : id = json['id'],
      name = json['originalName'],
      sizeBytes = json['sizeBytes'];
}

class TaskComment {
  final String author;
  final bool byOwner;
  final String text;
  final DateTime at;

  TaskComment.fromJson(Map<String, dynamic> json)
    : author = json['author'],
      byOwner = json['byOwner'],
      text = json['text'],
      at = DateTime.parse(json['at']);
}
