import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_dialog.dart';
import 'package:sahayak_mobile/components/forms/app_field.dart';
import 'package:sahayak_mobile/components/forms/app_text_input.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// Pops true when the name was changed.
class RenameDialog extends StatefulWidget {
  final String incidentId;
  final String name;

  const RenameDialog({super.key, required this.incidentId, required this.name});

  @override
  State<RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<RenameDialog> {
  late final _name = TextEditingController(text: widget.name);
  bool _isSaving = false;
  String? _error;

  String get _newName => _name.text.trim();
  bool get _canSave =>
      !_isSaving && _newName.length >= 3 && _newName != widget.name;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_canSave) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await api.patch('/incidents/${widget.incidentId}', {'name': _newName});
      showToast('Incident name changed.');
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = errorDetail(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) => AppDialog(
    title: 'Change the incident name',
    description:
        'Everyone sees the new name at once. The incident ID and messages '
        'already sent keep the old name.',
    busy: _isSaving,
    actions: [
      AppButton(
        'Save name',
        busy: _isSaving,
        onPressed: _canSave ? _save : null,
      ),
      AppButton(
        'Cancel',
        kind: ButtonKind.outline,
        onPressed: _isSaving ? null : () => Navigator.pop(context),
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
            maxLength: 200,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            onSubmitted: _save,
          ),
          if (_error != null)
            Text(
              _error!,
              style: kTextXs.medium.colored(context.colors.destructive),
            ),
        ],
      ),
    ],
  );
}
