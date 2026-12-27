// Small rules of the live meeting, the same as on the website.

final _meetCode = RegExp(r'^[a-z]{3}-[a-z]{4}-[a-z]{3}$');
final _zoomId = RegExp(r'^\d{9,11}$');
final _maskedWord = RegExp(
  r'(?<![\p{L}\p{M}\p{N}*])\p{L}\*\*\*(?![\p{L}\p{M}\p{N}*])',
  unicode: true,
);

/// A Google Meet or Zoom link of a call that the note-taker can join.
bool isCallLink(String link) {
  final uri = Uri.tryParse(link.trim());
  if (uri == null || uri.scheme != 'https') return false;
  final parts = uri.path.split('/').where((part) => part.isNotEmpty).toList();
  if (uri.host == 'meet.google.com') {
    return parts.isNotEmpty && _meetCode.hasMatch(parts.first.toLowerCase());
  }
  if (uri.host == 'zoom.us' || uri.host.endsWith('.zoom.us')) {
    final marker = parts.indexWhere((part) => part == 'j' || part == 'w');
    return marker >= 0 &&
        marker + 1 < parts.length &&
        _zoomId.hasMatch(parts[marker + 1]);
  }
  return false;
}

/// The server hid an offensive word, usually a mishearing: "h***".
bool hasMaskedWord(String? text) => text != null && _maskedWord.hasMatch(text);

/// "00:42:07" since [startedAt].
String meetingTimer(DateTime startedAt, DateTime now) {
  final passed = now.difference(startedAt);
  final seconds = passed.isNegative ? 0 : passed.inSeconds;
  String two(int n) => '$n'.padLeft(2, '0');
  return '${two(seconds ~/ 3600)}:${two(seconds ~/ 60 % 60)}:'
      '${two(seconds % 60)}';
}
