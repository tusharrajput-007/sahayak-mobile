import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/forms/toggles.dart';
import 'package:sahayak_mobile/components/forms/user_picker.dart';
import 'package:sahayak_mobile/screens/meetings/removable_chip.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// The users to invite: a checklist, and the chosen ones as chips below it.
class MembersField extends StatelessWidget {
  /// Null while loading.
  final List<PickerUser>? users;
  final String emptyText;
  final Set<String> selected;

  /// Names of people who may not be in [users], by id.
  final Map<String, String> names;
  final bool allStates;
  final ValueChanged<bool> onAllStates;
  final ValueChanged<PickerUser> onToggle;
  final ValueChanged<String> onRemove;

  const MembersField({
    super.key,
    required this.users,
    required this.emptyText,
    required this.selected,
    required this.names,
    required this.allStates,
    required this.onAllStates,
    required this.onToggle,
    required this.onRemove,
  });

  static const _listHeight = 256.0;

  @override
  Widget build(BuildContext context) {
    final names = {for (final u in users ?? <PickerUser>[]) u.id: u.name}
      ..addAll(this.names);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onAllStates(!allStates),
          child: Row(
            spacing: 8,
            children: [
              AppSwitch(
                value: allStates,
                onChanged: onAllStates,
                label: 'Show users from all states',
              ),
              const Expanded(
                child: ExcludeSemantics(
                  child: Text('Show users from all states', style: kTextSm),
                ),
              ),
            ],
          ),
        ),
        Container(
          height: _listHeight,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            border: Border.all(color: context.colors.border),
            borderRadius: BorderRadius.circular(kRadiusLg),
          ),
          child: UserPicker(
            users: users,
            selected: selected,
            onToggle: onToggle,
            emptyText: emptyText,
          ),
        ),
        if (selected.isNotEmpty)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final id in selected)
                RemovableChip(
                  label: names[id] ?? 'Selected user',
                  removeLabel: 'Remove ${names[id] ?? 'member'}',
                  onRemove: () => onRemove(id),
                ),
            ],
          ),
      ],
    );
  }
}
