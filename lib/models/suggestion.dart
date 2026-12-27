import 'dart:math';

import 'package:sahayak_mobile/models/ref.dart';

/// A decision or an action item: suggested, or approved and so part of the minutes.
class Suggestion {
  final String id;
  final String kind; // a key of kSuggestionKindLabels
  final String origin; // a key of kSuggestionOriginLabels
  final bool isApproved;
  final String text;
  final Ref? owner;

  /// The owner as heard in the meeting.
  final String? heardOwner;
  final Ref? district;
  final DateTime? dueAt;

  /// The id and the code of the task made from it.
  final Ref? task;

  /// Why it cannot become a task yet.
  final String? conversionProblem;
  final PendingChange? pendingChange;

  Suggestion.fromJson(Map<String, dynamic> json)
    : id = json['id'],
      kind = json['kind'],
      origin = json['origin'],
      isApproved = json['status'] == 'APPROVED',
      text = json['text'],
      owner = refOf(json['owner']),
      heardOwner = json['ownerName'],
      district = refOf(json['district']),
      dueAt = DateTime.tryParse(json['dueAt'] ?? ''),
      task = json['task'] == null
          ? null
          : (id: json['task']['id'], name: json['task']['code']),
      conversionProblem = json['conversionProblem'],
      pendingChange = json['pendingChange'] == null
          ? null
          : PendingChange.fromJson(json['pendingChange']);

  bool get isAction => kind == 'ACTION';
}

/// Something said later in the meeting about an item a person already approved or edited.
/// The editor decides on it.
class PendingChange {
  final String text;
  final Ref? owner;
  final DateTime? dueAt;

  /// The item is no longer needed.
  final bool isCancel;

  /// The last transcript line it rests on.
  final int? line;

  PendingChange.fromJson(Map<String, dynamic> json)
    : text = json['text'],
      owner = refOf(json['owner']),
      dueAt = DateTime.tryParse(json['dueAt'] ?? ''),
      isCancel = json['cancel'],
      line = (json['sourceSeqs'] as List).cast<int>().fold(
        null,
        (last, seq) => last == null ? seq : max(last, seq),
      );
}
