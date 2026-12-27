import 'package:flutter_test/flutter_test.dart';
import 'package:sahayak_mobile/models/task_card.dart';
import 'package:sahayak_mobile/screens/tasks/task_rules.dart';
import 'package:sahayak_mobile/utils/format.dart';

import 'tasks_fixtures.dart';

void main() {
  final due = DateTime.utc(2026, 6, 20, 12);
  TaskCard task({String status = 'NEW', DateTime? doneAt, String? code}) =>
      TaskCard.fromJson(
        taskJson(status: status, dueAt: due, doneAt: doneAt, code: code),
      );

  test('durations', () {
    expect(
      [34, 60, 138, 24 * 60, 27 * 60].map((m) => minutesText(m.toDouble())),
      ['34 min', '1 h', '2 h 18 min', '1 d', '1 d 3 h'],
    );
  });

  test('deadline texts', () {
    String text(Duration later) =>
        deadlineText(task(), now: due.add(later)).text;
    expect(text(const Duration(hours: -2, minutes: -18)), '2 h 18 min left');
    expect(text(const Duration(seconds: 5)), 'Deadline passed 1 min ago');
    expect(deadlineText(task(), now: due).overdue, false);

    String done(Duration later) =>
        deadlineText(task(status: 'DONE', doneAt: due.add(later))).text;
    expect(done(const Duration(seconds: 30)), 'Done on time');
    expect(done(const Duration(minutes: 5)), 'Done 5 min after the deadline');
  });

  test('moves on the board', () {
    Map<String, bool> moves(String status, bool forward, bool back) =>
        boardMoves(
          task(status: status),
          canForward: forward,
          canBack: back,
        );
    expect(moves('NEW', true, true), {'ACKNOWLEDGED': false});
    expect(moves('IN_PROGRESS', true, true), {
      'DONE': false,
      'BLOCKED': false,
      'ACKNOWLEDGED': true,
    });
    expect(moves('IN_PROGRESS', false, true), {'ACKNOWLEDGED': true});
    expect(moves('DONE', true, false), isEmpty);
    expect(moves('BLOCKED', false, true), isEmpty);
  });

  test('the same deadline is ordered by number, not by text', () {
    final low = task(code: 'T-9999');
    final high = task(code: 'T-10000');
    expect((landsBefore(low, high), landsBefore(high, low)), (true, false));
  });

  test('reasons', () {
    bool enough(String text, String to, {bool back = false}) =>
        isReasonEnough(text, to, back: back);
    expect(enough('', 'DONE'), true);
    expect(enough(' ab ', 'BLOCKED'), false);
    expect(enough('Blocked. ', 'BLOCKED'), false);
    expect(enough('No boats', 'BLOCKED'), true);
    expect(enough('ab', 'IN_PROGRESS', back: true), false);
    expect(enough('In progress', 'IN_PROGRESS', back: true), true);
  });

  test('small texts', () {
    expect(maskMobile('+919000012318'), '+91 90••• ••318');
    expect(maskMobile(null), '—');
    expect(channelText('IN_APP+SMS'), 'SAHAYAK Notifications + SMS');
    expect(taskActionLabel('BLOCKED', 'IN_PROGRESS'), 'Unblock · in progress');
  });

  test('a new task is due an hour after the next whole hour in India', () {
    // 10:20 and 23:30 IST
    expect(
      [
        DateTime.utc(2026, 6, 20, 4, 50),
        DateTime.utc(2026, 6, 20, 18),
      ].map(defaultDeadline),
      [(day: '2026-06-20', time: '12:00'), (day: '2026-06-21', time: '01:00')],
    );
  });

  test('uploads', () {
    expect(uploadProblem('TEST- plan.PDF', 1000), null);
    expect(uploadProblem('run.exe', 1000), startsWith('Only PDF, PNG'));
    expect(uploadProblem('pdf', 1000), startsWith('Only PDF, PNG'));
    expect(
      uploadProblem('a.pdf', 10 * 1024 * 1024 + 1),
      'The file is larger than 10 MB.',
    );
  });
}
