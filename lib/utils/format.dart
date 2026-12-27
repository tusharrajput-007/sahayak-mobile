import 'dart:math';

import 'package:intl/intl.dart';

// Every date is shown in Indian time (UTC+5:30, no daylight saving), wherever the phone is.
// Form values are the website's: a day is 'yyyy-MM-dd', a time is 'HH:mm', '' means empty.

const kNoValue = '—';
const kIstOffset = Duration(hours: 5, minutes: 30);

final _date = DateFormat('dd-MMM-yyyy');
final _time = DateFormat('hh:mm a');
final _timeSeconds = DateFormat('hh:mm:ss a');
final _isoDay = DateFormat('yyyy-MM-dd');
final _isoTime = DateFormat('HH:mm');

/// The same moment with the clock of India in its fields.
DateTime toIst(DateTime moment) => moment.toUtc().add(kIstOffset);

String _show(DateFormat format, DateTime? moment) =>
    moment == null ? kNoValue : format.format(toIst(moment));

/// "20-Jun-2026"
String formatDate(DateTime? moment) => _show(_date, moment);

/// "09:30 AM"
String formatTime(DateTime? moment, {bool seconds = false}) =>
    _show(seconds ? _timeSeconds : _time, moment);

/// "20-Jun-2026, 09:30 AM"
String formatDateTime(DateTime? moment) =>
    moment == null ? kNoValue : '${formatDate(moment)}, ${formatTime(moment)}';

/// "20-Jun-2026, 10:00 AM – 11:30 AM", or both dates when it spans days.
String formatRange(DateTime start, DateTime end) =>
    formatDate(start) == formatDate(end)
    ? '${formatDateTime(start)} – ${formatTime(end)}'
    : '${formatDateTime(start)} – ${formatDateTime(end)}';

/// "1:30 hrs"
String formatDuration(DateTime start, DateTime end) {
  final minutes = max(0, (end.difference(start).inSeconds / 60).round());
  return '${minutes ~/ 60}:${'${minutes % 60}'.padLeft(2, '0')} hrs';
}

/// "just now", "5 min ago", "3 hr ago", "2 days ago"; older than a week: the date.
String formatRelative(DateTime moment, {DateTime? now}) {
  final age = (now ?? DateTime.now()).difference(moment);
  if (age.inMinutes < 1) return 'just now';
  if (age.inMinutes < 60) return '${age.inMinutes} min ago';
  if (age.inHours < 24) return '${age.inHours} hr ago';
  if (age.inDays < 7) {
    return '${age.inDays} day${age.inDays == 1 ? '' : 's'} ago';
  }
  return formatDate(moment);
}

/// 'yyyy-MM-dd' as "20-Jun-2026".
String formatDay(String day) =>
    day.isEmpty ? kNoValue : _date.format(DateTime.parse(day));

String todayIst() => _isoDay.format(toIst(DateTime.now()));

/// A calendar day (date only) as 'yyyy-MM-dd'.
String isoDay(DateTime day) => _isoDay.format(day);

/// The India day and time of a moment, for the date and time fields of a form.
({String day, String time}) istParts(DateTime moment) {
  final ist = toIst(moment);
  return (day: _isoDay.format(ist), time: _isoTime.format(ist));
}

/// An India day and time as a moment (UTC). Send it with `toIso8601String()`.
DateTime istToUtc(String day, String time) =>
    DateTime.parse('${day}T$time:00Z').subtract(kIstOffset);

/// "+91 9876543210"
String formatMobile(String? mobile) =>
    mobile == null || mobile.isEmpty ? kNoValue : '+91 $mobile';

/// Numbers are masked on every screen but the edit form: "+91 94••• ••318".
String maskMobile(String? mobile) {
  if (mobile == null || mobile.isEmpty) return kNoValue;
  final digits = mobile.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 10) return '+91 ••••• •••••';
  final number = digits.substring(digits.length - 10);
  return '+91 ${number.substring(0, 2)}••• ••${number.substring(7)}';
}

const _channelLabels = {
  'IN_APP': 'SAHAYAK Notifications',
  'EMAIL': 'Email',
  'SMS': 'SMS',
  'WHATSAPP': 'WhatsApp',
  'LINK': 'Owner link',
  'CONSOLE': 'SAHAYAK app',
};

/// "IN_APP+EMAIL" as "SAHAYAK Notifications + Email".
String channelText(String channel) =>
    channel.split('+').map((c) => _channelLabels[c] ?? c).join(' + ');

/// "12 KB", "1.4 MB"
String formatBytes(int bytes) {
  const mb = 1024 * 1024;
  if (bytes >= mb) return '${(bytes / mb).toStringAsFixed(1)} MB';
  final kb = (bytes / 1024).round();
  return '${kb < 1 ? 1 : kb} KB';
}

/// First letters of the first and last word.
String initials(String name) {
  final words = name.trim().split(RegExp(r'\s+'));
  if (words.first.isEmpty) return '?';
  final last = words.length > 1 ? words.last[0] : '';
  return (words.first[0] + last).toUpperCase();
}
