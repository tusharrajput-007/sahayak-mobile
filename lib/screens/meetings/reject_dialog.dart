import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_dialog.dart';
import 'package:sahayak_mobile/components/forms/app_text_input.dart';
import 'package:sahayak_mobile/components/forms/labeled_field.dart';
import 'package:sahayak_mobile/components/saves_in_place.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/models/meeting.dart';
import 'package:sahayak_mobile/models/suggestion.dart';
import 'package:sahayak_mobile/screens/meetings/meetings_constants.dart';
import 'package:sahayak_mobile/screens/meetings/room_writes.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/live_query.dart';

/// Asks for a [reason] and rejects [item].
Future<void> rejectSuggestion(
  BuildContext context,
  LiveQuery<MeetingRoom> query,
  Suggestion item, {
  String reason = '',
}) => showAppDialog(context, (_) => _RejectDialog(query, item, reason: reason));

class _RejectDialog extends StatefulWidget {
  final LiveQuery<MeetingRoom> query;
  final Suggestion item;
  final String reason;

  const _RejectDialog(this.query, this.item, {required this.reason});

  @override
  State<_RejectDialog> createState() => _RejectDialogState();
}

class _RejectDialogState extends State<_RejectDialog> with SavesInPlace {
  late final _reason = TextEditingController(text: widget.reason);

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _reject() => saveAndClose(() async {
    final reason = _reason.text.trim();
    await widget.query.show(
      api.post('/meeting-suggestions/${widget.item.id}/reject', {
        'reason': reason.isEmpty ? null : reason,
      }),
    );
    showToast('Rejected.');
  });

  @override
  Widget build(BuildContext context) => AppDialog(
    title: 'Reject suggestion',
    description: widget.item.text,
    busy: isSaving,
    actions: [
      AppButton(
        'Reject',
        kind: ButtonKind.destructive,
        busy: isSaving,
        onPressed: _reject,
      ),
      AppButton(
        'Cancel',
        kind: ButtonKind.outline,
        onPressed: isSaving ? null : () => Navigator.pop(context),
      ),
    ],
    children: [
      LabeledField(
        'Reason (optional)',
        child: AppTextInput(
          controller: _reason,
          label: 'Reason (optional)',
          lines: 2,
          maxLength: kRejectReasonLength,
          showCount: false,
        ),
      ),
      if (saveError != null) ErrorLine(saveError!),
    ],
  );
}
