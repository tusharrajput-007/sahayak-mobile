// Times of day as 'HH:mm' text, the way the website's time picker works.

const kTimeStepMinutes = 15;

final _hourMinute = RegExp(r'^(\d{2}):(\d{2})$');
final _typed = RegExp(r'^(\d{1,2})(?::?(\d{2}))?(a|am|a:m:?|p|pm|p:m:?)?$');

int? toMinutes(String time) {
  final m = _hourMinute.firstMatch(time);
  return m == null ? null : int.parse(m[1]!) * 60 + int.parse(m[2]!);
}

String fromMinutes(int minutes) =>
    '${'${minutes ~/ 60}'.padLeft(2, '0')}:${'${minutes % 60}'.padLeft(2, '0')}';

/// 12:00 AM to 11:45 PM, every 15 minutes.
final List<String> kTimeOptions = [
  for (var m = 0; m < 24 * 60; m += kTimeStepMinutes) fromMinutes(m),
];

/// 'HH:mm' as "09:30 AM".
String formatTimeOfDay(String time) {
  final minutes = toMinutes(time);
  if (minutes == null) return '—';
  final hour = minutes ~/ 60;
  final shown = '${hour % 12 == 0 ? 12 : hour % 12}'.padLeft(2, '0');
  return '$shown:${time.substring(3)} ${hour < 12 ? 'AM' : 'PM'}';
}

/// A typed time as 'HH:mm', or null. Accepts "10:40 am", "9p", "22:40", "1040", "7".
/// Without AM or PM the hour is read as 0 to 23.
String? parseTime(String input) {
  final text = input
      .toLowerCase()
      .replaceAll(RegExp(r'\s+'), '')
      .replaceAll('.', ':')
      .replaceAll(RegExp(r':(?=[ap])'), '');
  final m = _typed.firstMatch(text);
  if (m == null) return null;
  var hour = int.parse(m[1]!);
  final minute = int.parse(m[2] ?? '0');
  if (minute > 59) return null;
  final period = m[3]?[0];
  if (period != null) {
    if (hour < 1 || hour > 12) return null;
    hour = hour % 12 + (period == 'p' ? 12 : 0);
  } else if (hour > 23) {
    return null;
  }
  return fromMinutes(hour * 60 + minute);
}

/// "30 min", "1 hr", "1 hr 30 min", "25 hrs"
String formatDurationShort(int minutes) {
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (hours == 0) return '$rest min';
  final text = '$hours ${hours == 1 ? 'hr' : 'hrs'}';
  return rest == 0 ? text : '$text $rest min';
}
