import 'package:sahayak_mobile/screens/meetings/meetings_constants.dart';
import 'package:sahayak_mobile/utils/format.dart';

// Texts shown after a meeting was saved. [saved] is the answer of POST or PATCH /meetings.

/// "7 people notified by Email and SMS."
String notifiedText(Map<String, dynamic> notified) {
  final people = notified['people'] as int;
  final channels = notified['channels'] as List;
  if (people == 0) return 'Nobody new was notified.';
  final who = '$people ${people == 1 ? 'person' : 'people'} notified';
  return channels.isEmpty
      ? '$who in SAHAYAK.'
      : '$who by ${channels.join(' and ')}.';
}

/// The meeting was saved, but Google or Zoom refused; null when all went well.
String? videoWarning(Map<String, dynamic> saved, {required bool isNew}) {
  final failed = saved['videoFailed'];
  final provider = kVideoProviders[saved['videoProvider']];
  if (failed == null || provider == null) return null;
  final head = isNew ? 'Meeting created' : 'Meeting updated';
  final problem = switch (failed) {
    'create' =>
      'the ${provider.link} could not be created. '
          "Use '${provider.createButton}' on the meeting page to try again.",
    'update' =>
      'the ${provider.event} could not be updated. '
          "Use 'Retry' on the meeting page to try again.",
    _ => 'the ${provider.event} could not be deleted.',
  };
  return '$head, but $problem ${notifiedText(saved['notified'])}';
}

/// After a change of provider the old event stayed behind; null when it is gone.
String? leftoverWarning(Map<String, dynamic> saved) {
  final leftover = saved['videoLeftover'];
  final provider = kVideoProviders[leftover?['provider']];
  if (provider == null) return null;
  final time = formatDateTime(DateTime.parse(leftover['startAt']));
  return 'The old ${provider.event} could not be deleted '
      '(${provider.label} ${provider.accountLabel} ${leftover['account']}, '
      'id ${leftover['eventId']}, meeting time $time). '
      'Delete it by hand in ${provider.place}. ${leftover['error']}';
}
