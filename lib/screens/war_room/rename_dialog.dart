import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_dialog.dart';
import 'package:sahayak_mobile/components/forms/app_field.dart';
import 'package:sahayak_mobile/components/forms/app_text_input.dart';
import 'package:sahayak_mobile/components/forms/labeled_field.dart';
import 'package:sahayak_mobile/components/saves_in_place.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_constants.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// Pops true when the name was changed.
class RenameDialog extends StatefulWidget {
  final String incidentId;
  final String name;

  const RenameDialog({super.key, required this.incidentId, required this.name});

  @override
  State<RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<RenameDialog> with SavesInPlace {
  late final _name = TextEditingController(text: widget.name);

  String get _newName => _name.text.trim();
  bool get _canSave =>
      !isSaving && _newName.length >= 3 && _newName != widget.name;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_canSave) return;
    await saveAndClose(() async {
      await api.patch('/incidents/${widget.incidentId}', {'name': _newName});
      showToast('Incident name changed.');
      return true;
    });
  }

  @override
  Widget build(BuildContext context) => AppDialog(
    title: 'Change the incident name',
    description:
        'Everyone sees the new name at once. The incident ID and messages '
        'already sent keep the old name.',
    busy: isSaving,
    actions: [
      AppButton(
        'Save name',
        busy: isSaving,
        onPressed: _canSave ? _save : null,
      ),
      AppButton(
        'Cancel',
        kind: ButtonKind.outline,
        onPressed: isSaving ? null : () => Navigator.pop(context),
      ),
    ],
    children: [
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          const FieldLabel('Incident name'),
          AppTextInput(
            controller: _name,
            label: 'Incident name',
            maxLength: kIncidentNameLength,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            onSubmitted: _save,
          ),
          if (saveError != null) ErrorLine(saveError!, style: kTextXs.medium),
        ],
      ),
    ],
  );
}
