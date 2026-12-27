import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_sheet.dart';
import 'package:sahayak_mobile/components/forms/app_field.dart';
import 'package:sahayak_mobile/components/forms/app_form.dart';
import 'package:sahayak_mobile/components/forms/user_picker.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/screens/masters/teams/teams_constants.dart';
import 'package:sahayak_mobile/screens/masters/widgets/list_filter.dart';
import 'package:sahayak_mobile/screens/masters/widgets/lookup_builder.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

// The title, the filter and the buttons above and below the list
const _otherHeight = 352.0;
const _minListHeight = 256.0;

/// Adds people of the team's state who are not in the team yet.
class AddMembersSheet extends StatefulWidget {
  final MasterRecord team;

  const AddMembersSheet(this.team, {super.key});

  @override
  State<AddMembersSheet> createState() => _AddMembersSheetState();
}

class _AddMembersSheetState extends State<AddMembersSheet> {
  final _filters = <String, String>{};
  final _userIds = <String>{};
  bool _saving = false;

  late final _form = AppForm({
    'userIds': () => _userIds.isEmpty ? 'Select at least one user.' : null,
  }, values: () => [_userIds.join()]);

  late final Map<String, dynamic> _state = widget.team['state'];
  late final _memberIds = {
    for (final member in widget.team['members']) member['id'],
  };

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  void _toggle(PickerUser user) {
    setState(() {
      if (!_userIds.remove(user.id)) _userIds.add(user.id);
    });
    _form.changed('userIds');
  }

  Future<void> _save() async {
    if (!_form.validate()) return;
    setState(() => _saving = true);
    try {
      await api.post('/$kTeamsResource/${widget.team['id']}/members', {
        'userIds': [..._userIds],
      });
      final count = _userIds.length;
      showToast(
        '$count member${count == 1 ? '' : 's'} added to ${widget.team['name']}.',
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) _form.showError(e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => FormSheet(
    title: 'Add members',
    description:
        'Add people mapped to ${_state['name']} to ${widget.team['name']}. To add someone new, create them under Users first.',
    form: _form,
    saving: _saving,
    onSave: _save,
    saveLabel: 'Add to team',
    children: [
      FilterSelect(
        filter: kDepartmentFilter.of({'stateId': _state['id']}),
        values: _filters,
        onChanged: (id) => setState(() => _filters['departmentId'] = id),
      ),
      Stack(
        children: [
          AppField(
            form: _form,
            name: 'userIds',
            label: 'Users',
            required: true,
            child: SizedBox(
              height: max(
                _minListHeight,
                MediaQuery.sizeOf(context).height - _otherHeight,
              ),
              child: LookupBuilder(
                'users',
                query: {'stateId': _state['id'], ..._filters},
                builder: (rows) => UserPicker(
                  users: rows == null
                      ? null
                      : [
                          for (final user in rows)
                            if (!_memberIds.contains(user['id']))
                              PickerUser.fromJson(user),
                        ],
                  selected: _userIds,
                  onToggle: _toggle,
                  emptyText: _filters['departmentId']?.isNotEmpty ?? false
                      ? 'Everyone eligible in this department is already in the team.'
                      : 'Everyone eligible is already in the team.',
                ),
              ),
            ),
          ),
          Positioned(
            right: 0,
            child: MutedText(
              '${_userIds.length} selected',
              style: kTextXs.tabular,
            ),
          ),
        ],
      ),
    ],
  );
}
