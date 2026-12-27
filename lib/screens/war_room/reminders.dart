import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/screens/tasks/task_reminder.dart';
import 'package:sahayak_mobile/services/api.dart';

// "Send reminder" of the emergency call and of "Needs your attention". Each says in a toast what
// went out; a failure is thrown.

/// Reminds everyone who has not joined the emergency call.
Future<void> remindNotJoined(String incidentId) async {
  final result = await api.post('/incidents/$incidentId/recall');
  final int called = result['called'];
  if (called == 0) return showToast('Everyone has joined.');
  final people = called == 1 ? 'person' : 'people';
  showToast(
    'Reminder sent to $called $people${notSentText(result['notSent'])}.',
  );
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
