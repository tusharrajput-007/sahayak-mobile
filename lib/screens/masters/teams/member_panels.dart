import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/forms/user_picker.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/components/skeleton.dart';
import 'package:sahayak_mobile/screens/masters/teams/teams_constants.dart';
import 'package:sahayak_mobile/screens/masters/widgets/lookup_builder.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/format.dart';

/// Picks the members of a team: a department of the state, its users, and who is chosen so far.
class MemberPanels extends StatefulWidget {
  final String? stateId;
  final List<PickerUser> members;
  final ValueChanged<List<PickerUser>> onChanged;

  const MemberPanels({
    super.key,
    required this.stateId,
    required this.members,
    required this.onChanged,
  });

  @override
  State<MemberPanels> createState() => _MemberPanelsState();
}

class _MemberPanelsState extends State<MemberPanels> {
  String? _pickedId;

  void _remove(String id) =>
      widget.onChanged([...widget.members.where((m) => m.id != id)]);

  void _toggle(PickerUser user) => widget.members.any((m) => m.id == user.id)
      ? _remove(user.id)
      : widget.onChanged([...widget.members, user]);

  @override
  Widget build(BuildContext context) {
    final stateId = widget.stateId;
    return LookupBuilder(
      'departments',
      query: {'stateId': stateId},
      enabled: stateId != null,
      builder: (departments) {
        final rows = departments ?? const [];
        final departmentId = rows.any((d) => d['id'] == _pickedId)
            ? _pickedId
            : rows.firstOrNull?['id'];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            _Panel(
              title: 'Department',
              child: _departments(
                rows,
                departmentId,
                isLoading: departments == null,
              ),
            ),
            _Panel(
              title: 'Users',
              isFixed: true,
              child: LookupBuilder(
                'users',
                query: {'stateId': stateId, 'departmentId': departmentId},
                enabled: departmentId != null,
                builder: (users) => UserPicker(
                  users: departmentId == null
                      ? const []
                      : users
                            ?.map((user) => PickerUser.fromJson(user))
                            .toList(),
                  selected: {for (final member in widget.members) member.id},
                  onToggle: _toggle,
                  emptyText: stateId == null
                      ? 'Select a state first.'
                      : departmentId == null
                      ? 'Pick a department first.'
                      : 'No active users of this department are mapped to this state.',
                ),
              ),
            ),
            _Panel(
              title: 'Selected members',
              count: widget.members.length,
              child: _selected(),
            ),
          ],
        );
      },
    );
  }

  Widget _departments(
    List<dynamic> rows,
    String? chosenId, {
    required bool isLoading,
  }) {
    if (widget.stateId == null) {
      return const _Note('Select a state to see its departments.');
    }
    if (isLoading) {
      return Column(
        spacing: 16,
        children: [
          const SizedBox(),
          for (var i = 0; i < 4; i++)
            const Skeleton(height: 16, widthFactor: 0.75),
          const SizedBox(),
        ],
      );
    }
    if (rows.isEmpty) {
      return const _Note(
        'No departments are mapped to this state yet. Map one under Masters › Departments.',
      );
    }
    return ListView.separated(
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      itemCount: rows.length,
      separatorBuilder: (_, _) => const SizedBox(height: 4),
      itemBuilder: (context, i) {
        final c = context.colors;
        final isChosen = rows[i]['id'] == chosenId;
        return Semantics(
          button: true,
          selected: isChosen,
          child: Material(
            color: isChosen
                ? c.primary.withValues(alpha: 0.1)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(kRadiusMd),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => setState(() => _pickedId = rows[i]['id']),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Text(
                  rows[i]['label'],
                  style: isChosen ? kTextSm.medium.colored(c.primary) : kTextSm,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _selected() {
    if (widget.members.isEmpty) {
      return const _Note('Click people in the users list to add them.');
    }
    return ListView.separated(
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      itemCount: widget.members.length,
      separatorBuilder: (_, _) => const SizedBox(height: 4),
      itemBuilder: (context, i) {
        final member = widget.members[i];
        return Container(
          padding: const EdgeInsets.only(left: 12),
          decoration: BoxDecoration(
            color: context.colors.muted.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(kRadiusMd),
          ),
          child: Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(member.name, style: kTextSm.medium),
                      MutedText(member.role ?? kNoValue, style: kTextXs),
                    ],
                  ),
                ),
              ),
              AppIconButton(
                LucideIcons.x,
                label: 'Remove ${member.name}',
                onPressed: () => _remove(member.id),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A framed list that scrolls inside.
class _Panel extends StatelessWidget {
  final String title;
  final int? count;

  /// Always the full height, not only up to it.
  final bool isFixed;
  final Widget child;

  const _Panel({
    required this.title,
    this.count,
    this.isFixed = false,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(
      minHeight: isFixed ? kMemberPanelHeight : 0,
      maxHeight: kMemberPanelHeight,
    ),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      border: Border.all(color: context.colors.border),
      borderRadius: BorderRadius.circular(kRadiusLg),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text.rich(
          TextSpan(
            text: title,
            children: [
              if (count != null)
                TextSpan(
                  text: ' ($count)',
                  style: kTextSm.tabular.colored(
                    context.colors.mutedForeground,
                  ),
                ),
            ],
          ),
          style: kTextSm.medium,
        ),
        Flexible(fit: isFixed ? FlexFit.tight : FlexFit.loose, child: child),
      ],
    ),
  );
}

class _Note extends StatelessWidget {
  final String text;

  const _Note(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 24),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: kTextSm.colored(context.colors.mutedForeground),
    ),
  );
}
