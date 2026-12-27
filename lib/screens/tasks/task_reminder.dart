import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/utils/format.dart';

/// Reminds the owner of a task and says in a toast what went out; a failure is thrown.
/// [sentText] starts that toast: the Tasks page and the War Room word it differently.
/// Returns the server's answer: the task, for a page that shows it.
Future<dynamic> remindTaskOwner(
  String taskId, {
  required String Function(String owner) sentText,
}) async {
  final result = await api.post('/tasks/$taskId/remind');
  final String name = result['owner']['name'];
  final String? channels = result['remindedVia'];
  final String? notSent = result['notSent'];
  if (channels != null) {
    final by = channelText(channels);
    showToast('${sentText(name)} by $by${notSentText(notSent)}.');
  } else {
    showToast(
      notSent == null
          ? '$name has no way to be reminded.'
          : '$name was not reminded: $notSent.',
      kind: ToastKind.warning,
    );
  }
  return result;
}

/// " (SMS not sent)"; empty when all went out.
String notSentText(String? notSent) => notSent == null ? '' : ' ($notSent)';
