import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/app_dialog.dart';
import 'package:sahayak_mobile/components/app_sheet.dart';
import 'package:sahayak_mobile/components/forms/app_form.dart';
import 'package:sahayak_mobile/components/forms/toggles.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/session.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// The add and edit sheet of a master: [children] are its fields; the status switch and the
/// saving are the same everywhere.
class MasterFormSheet extends StatefulWidget {
  /// The start of the permissions and, without a [path], the path in the API, e.g. "team-types".
  final String resource;
  final String? path;

  /// As in "Team type added."
  final String noun;

  /// Null = add.
  final MasterRecord? record;

  /// The name in the texts, when the record has no "name".
  final String? recordName;

  /// The text under the title when adding.
  final String? addDescription;
  final String? editDescription;

  /// Why the user may not change the status of this record.
  final String? statusLockedText;
  final String disableText;
  final AppForm form;
  final Map<String, dynamic> Function() body;
  final List<Widget> children;

  const MasterFormSheet({
    super.key,
    required this.resource,
    this.path,
    required this.noun,
    required this.record,
    this.recordName,
    this.addDescription,
    this.editDescription,
    this.statusLockedText,
    required this.disableText,
    required this.form,
    required this.body,
    required this.children,
  });

  @override
  State<MasterFormSheet> createState() => _MasterFormSheetState();
}

class _MasterFormSheetState extends State<MasterFormSheet> {
  late bool _isActive = widget.record?['isActive'] ?? true;
  bool _saving = false;

  String get _name => widget.recordName ?? widget.record!['name'];

  Future<void> _save() async {
    if (!widget.form.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      if (await _send() && mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) widget.form.showError(e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// False when the user backed out of disabling the record.
  Future<bool> _send() async {
    final path = '/${widget.path ?? widget.resource}';
    final record = widget.record;
    if (record == null) {
      await api.post(path, widget.body());
      showToast('${widget.noun} added.');
      return true;
    }

    final statusChanged = _isActive != record['isActive'];
    if (statusChanged && !_isActive) {
      final confirmed = await showConfirm(
        context,
        title: 'Disable $_name?',
        description: widget.disableText,
        confirmLabel: 'Disable',
        destructive: true,
      );
      if (!confirmed) return false;
    }
    final recordPath = '$path/${record['id']}';
    await api.patch(recordPath, widget.body());
    // The status has its own permission, so also its own call
    if (statusChanged) {
      await api.patch('$recordPath/status', {'isActive': _isActive});
    }
    showToast('${widget.noun} updated.');
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final record = widget.record;
    final locked = widget.statusLockedText;
    // "Team type" becomes "team type", "IRS post" stays
    final noun = widget.noun.replaceFirstMapped(
      RegExp('^[A-Z](?=[a-z])'),
      (letter) => letter[0]!.toLowerCase(),
    );
    return FormSheet(
      title: record == null ? 'Add $noun' : 'Edit $noun',
      description: record == null
          ? widget.addDescription ?? 'New ${noun}s start enabled.'
          : widget.editDescription ?? 'Change the details of $_name.',
      form: widget.form,
      isDirty: record != null && _isActive != record['isActive'],
      saving: _saving,
      onSave: _save,
      children: [
        ...widget.children,
        if (record != null &&
            context.read<Session>().can('${widget.resource}:toggle'))
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              SwitchRow(
                label: 'Status',
                description: _isActive ? 'Enabled' : 'Disabled',
                value: _isActive,
                onChanged: locked != null
                    ? null
                    : (value) => setState(() => _isActive = value),
              ),
              if (locked != null) MutedText(locked, style: kTextXs),
            ],
          ),
      ],
    );
  }
}
