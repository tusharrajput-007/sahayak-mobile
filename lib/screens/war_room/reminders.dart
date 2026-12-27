import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_constants.dart';
import 'package:sahayak_mobile/services/api.dart';

// "Send reminder" of the emergency call and of "Needs your attention". Each says in a toast what
// went out; a failure is thrown.

String _held(String? notSent) => notSent == null ? '' : ' ($notSent)';

/// Reminds everyone who has not joined the emergency call.
Future<void> remindNotJoined(String incidentId) async {
  final result = await api.post('/incidents/$incidentId/recall');
  final int called = result['called'];
  if (called == 0) return showToast('Everyone has joined.');
  final people = called == 1 ? 'person' : 'people';
  showToast('Reminder sent to $called $people${_held(result['notSent'])}.');
}

/// Reminds the owner of a task.
Future<void> remindTaskOwner(String taskId) async {
  final result = await api.post('/tasks/$taskId/remind');
  final String name = result['owner']['name'];
  final String? channels = result['remindedVia'];
  final String? notSent = result['notSent'];
  if (channels != null) {
    final by = channelText(channels);
    showToast('Reminder sent to $name by $by${_held(notSent)}.');
  } else {
    showToast(
      notSent == null
          ? '$name has no way to be reminded.'
          : '$name was not reminded: $notSent.',
      kind: ToastKind.warning,
    );
  }
}

/// Reminds every district whose situation report is late.
Future<void> remindLateDistricts(String cycleId) async {
  final result = await api.post('/sitreps/cycles/$cycleId/remind', const {});
  final count = (result['reminded'] as List).length;
  showToast(
    '$count ${count == 1 ? 'district' : 'districts'} reminded '
    '(SAHAYAK Notifications and SMS to the DDMA and DC).',
  );
}
