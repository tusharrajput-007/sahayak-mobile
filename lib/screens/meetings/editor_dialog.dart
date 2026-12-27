import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_dialog.dart';
import 'package:sahayak_mobile/components/forms/labeled_field.dart';
import 'package:sahayak_mobile/components/forms/selects.dart';
import 'package:sahayak_mobile/components/saves_in_place.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/models/meeting.dart';
import 'package:sahayak_mobile/screens/meetings/room_writes.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/live_query.dart';
import 'package:sahayak_mobile/services/lookups.dart';
import 'package:sahayak_mobile/utils/format.dart';

/// Chooses who approves the minutes.
Future<void> changeEditor(BuildContext context, LiveQuery<MeetingRoom> query) =>
    showAppDialog(context, (_) => _EditorDialog(query));

class _EditorDialog extends StatefulWidget {
  final LiveQuery<MeetingRoom> query;

  const _EditorDialog(this.query);

  @override
  State<_EditorDialog> createState() => _EditorDialogState();
}

class _EditorDialogState extends State<_EditorDialog> with SavesInPlace {
  late final _room = widget.query.data!;
  late final _people = LiveQuery<List<dynamic>>(
    () async =>
        await api.get('/meetings/editors', query: {'stateId': _room.stateId}),
  );
  late String? _editorId = _room.editor?.id;

  @override
  void dispose() {
    _people.dispose();
    super.dispose();
  }

  Future<void> _save() => saveAndClose(() async {
    final room = await widget.query.show(
      api.post('/meetings/${_room.meeting.id}/editor', {
        'editorUserId': _editorId,
      }),
    );
    showToast('Editor is now ${room.editor?.name ?? kNoValue}.');
  });

  @override
  Widget build(BuildContext context) => AppDialog(
    title: 'Editor of the minutes',
    description:
        'The editor approves or rejects every suggestion. '
        'Only approved items are in the minutes.',
    busy: isSaving,
    actions: [
      AppButton(
        'Save',
        busy: isSaving,
        onPressed: _editorId == null ? null : _save,
      ),
      AppButton(
        'Cancel',
        kind: ButtonKind.outline,
        onPressed: isSaving ? null : () => Navigator.pop(context),
      ),
    ],
    children: [
      LabeledField(
        'Editor',
        child: ListenableBuilder(
          listenable: _people,
          builder: (context, _) => SearchableSelect(
            options: lookupOptions(_people.data ?? const []),
            value: _editorId,
            onChanged: (id) => setState(() => _editorId = id),
            placeholder: 'Select a person',
          ),
        ),
      ),
      if (saveError != null) ErrorLine(saveError!),
    ],
  );
}
