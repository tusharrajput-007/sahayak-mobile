import 'package:flutter_test/flutter_test.dart';
import 'package:sahayak_mobile/components/forms/date_time_pickers.dart';
import 'package:sahayak_mobile/components/user_avatar.dart';
import 'package:sahayak_mobile/models/incident.dart';
import 'package:sahayak_mobile/utils/format.dart';
import 'package:sahayak_mobile/utils/time_of_day.dart';

void main() {
  final late = DateTime.utc(2026, 6, 20, 20); // 21-Jun, 01:30 AM in India

  test('dates and times are Indian', () {
    expect(formatDateTime(late), '21-Jun-2026, 01:30 AM');
    expect(formatDateTime(null), '—');
    expect(istParts(late), (day: '2026-06-21', time: '01:30'));
    expect(istToUtc('2026-06-21', '01:30'), late);
    expect(formatDay('2026-06-20'), '20-Jun-2026');
  });

  test('ranges and durations', () {
    final end = late.add(const Duration(minutes: 90));
    expect(formatRange(late, end), '21-Jun-2026, 01:30 AM – 03:00 AM');
    expect(formatDuration(late, end), '1:30 hrs');
    expect(formatDurationShort(90), '1 hr 30 min');
    expect(formatDurationShort(1500), '25 hrs');
  });

  test('relative times', () {
    String ago(Duration age) => formatRelative(late.subtract(age), now: late);
    expect(ago(const Duration(seconds: 20)), 'just now');
    expect(ago(const Duration(minutes: 5)), '5 min ago');
    expect(ago(const Duration(hours: 30)), '1 day ago');
    expect(ago(const Duration(days: 8)), '13-Jun-2026');
  });

  test('typed times', () {
    expect(parseTime('10:40 pm'), '22:40');
    expect(parseTime('9p'), '21:00');
    expect(parseTime('940'), '09:40');
    expect(parseTime('12 am'), '00:00');
    expect(parseTime('7'), '07:00');
    expect(parseTime('25:00'), null);
    expect(parseTime('soon'), null);
    expect(formatTimeOfDay('00:05'), '12:05 AM');
  });

  test('end times come after the start and show their duration', () {
    final sameDay = endTimeOptions(['09:00', '10:00', '11:30'], '10:00', 0);
    expect(sameDay.single.label, '11:30 AM · 1 hr 30 min');
    expect(endTimeOptions(['09:00'], '10:00', 1).single.value, '09:00');
  });

  test('the opening day is Day 1, by the Indian calendar', () {
    final opened = DateTime.utc(2026, 6, 20, 18, 20); // 11:50 PM in India
    expect(incidentDay(opened, now: opened), 1);
    expect(
      incidentDay(opened, now: opened.add(const Duration(minutes: 20))),
      2,
    );
  });

  test('small helpers', () {
    expect(initials('Asha Rani Das'), 'AD');
    expect(initials(' '), '?');
    expect(formatBytes(300), '1 KB');
    expect(formatBytes(1500000), '1.4 MB');
    expect(avatarTint('Asha Das'), avatarTint('Asha Das'));
  });
}
