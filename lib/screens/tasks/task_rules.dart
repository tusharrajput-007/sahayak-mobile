import 'dart:math';

import 'package:sahayak_mobile/models/task_card.dart';
import 'package:sahayak_mobile/screens/tasks/tasks_constants.dart';
import 'package:sahayak_mobile/utils/format.dart';

// The website's rules and texts of tasks (packages/shared/src/constants/tasks.ts).

/// "34 min", "2 h 18 min", "1 d 3 h"
String minutesText(double value) {
  final minutes = max(0, value.round());
  if (minutes < 60) return '$minutes min';
  final hours = minutes ~/ 60;
  if (hours < 24) {
    return minutes % 60 == 0 ? '$hours h' : '$hours h ${minutes % 60} min';
  }
  return hours % 24 == 0
      ? '${hours ~/ 24} d'
      : '${hours ~/ 24} d ${hours % 24} h';
}

/// "2 h 18 min left", "Deadline passed 34 min ago" or "Done on time".
({String text, bool overdue}) deadlineText(TaskCard task, {DateTime? now}) {
  double minutes(DateTime from, DateTime to) =>
      to.difference(from).inMilliseconds / Duration.millisecondsPerMinute;

  if (task.status == 'DONE') {
    final late = minutes(task.dueAt, task.doneAt ?? task.dueAt);
    return (
      text: late >= 1
          ? 'Done ${minutesText(late)} after the deadline'
          : 'Done on time',
      overdue: false,
    );
  }
  final left = minutes(now ?? DateTime.now(), task.dueAt);
  return left < 0
      ? (
          text: 'Deadline passed ${minutesText(max(1, -left))} ago',
          overdue: true,
        )
      : (text: '${minutesText(left)} left', overdue: false);
}

/// The columns a card may be dragged to, each with true when that is a step back.
Map<String, bool> boardMoves(
  TaskCard task, {
  required bool canForward,
  required bool canBack,
}) => {
  if (canForward)
    for (final to in kTaskMoves[task.status]!) to: false,
  if (canBack)
    for (final to in kTaskBackMoves[task.status] ?? <String>[]) to: true,
};

/// The board's order: deadline, then task number.
bool landsBefore(TaskCard a, TaskCard b) {
  int number(TaskCard task) =>
      int.parse(task.code.replaceAll(RegExp(r'\D'), ''));
  final byDeadline = a.dueAt.compareTo(b.dueAt);
  return byDeadline < 0 || (byDeadline == 0 && number(a) < number(b));
}

/// Is [text] enough for this move? Moving back and Blocked need a reason, and "Blocked" is none.
bool isReasonEnough(String text, String to, {required bool back}) {
  final reason = text.trim();
  if (!back && to != 'BLOCKED') return true;
  final onlyRepeats =
      !back &&
      reason.replaceFirst(RegExp(r'[.!\s]+$'), '').toLowerCase() ==
          kTaskStatusLabels[to]!.toLowerCase();
  return reason.length >= kTaskReasonMin && !onlyRepeats;
}

/// The text of the button that moves a task on.
String taskActionLabel(String from, String to) => switch (to) {
  'ACKNOWLEDGED' => 'Acknowledge',
  'IN_PROGRESS' when from == 'BLOCKED' => 'Unblock · in progress',
  _ => kTaskStatusLabels[to]!,
};

/// "IN_APP+EMAIL" as "SAHAYAK Notifications + Email".
String channelText(String channel) =>
    channel.split('+').map((c) => kTaskChannelLabels[c] ?? c).join(' + ');

/// The parts that are there, e.g. "Nodal Officer · +91 90••• ••007".
String joinDots(List<String?> parts) =>
    parts.where((part) => part != null && part.isNotEmpty).join(' · ');

/// "+91 94••• ••318"
String maskMobile(String? mobile) {
  if (mobile == null || mobile.isEmpty) return kNoValue;
  final digits = mobile.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 10) return '+91 ••••• •••••';
  final number = digits.substring(digits.length - 10);
  return '+91 ${number.substring(0, 2)}••• ••${number.substring(7)}';
}

/// The deadline a new task starts with: one hour after the next whole hour, in India.
({String day, String time}) defaultDeadline(DateTime now) {
  final parts = istParts(now.add(const Duration(hours: 2)));
  return (day: parts.day, time: '${parts.time.substring(0, 2)}:00');
}

/// Why a file cannot be uploaded, or null. The server checks again.
String? uploadProblem(String name, int? sizeBytes) {
  final extension = name.contains('.') ? name.split('.').last : '';
  if (!kUploadExtensions.contains(extension.toLowerCase())) {
    return 'Only $kUploadTypesText files are allowed.';
  }
  return isTooLarge(sizeBytes) ? kFileTooLarge : null;
}

bool isTooLarge(int? sizeBytes) =>
    (sizeBytes ?? 0) > kUploadMaxMb * 1024 * 1024;
