import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/app_menu.dart';
import 'package:sahayak_mobile/components/badges.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/screens/masters/teams/teams_constants.dart';
import 'package:sahayak_mobile/screens/masters/widgets/lookup_builder.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/session.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// What the team is doing. For those who may edit an enabled team also the menu to change it.
class TeamStatusControl extends StatefulWidget {
  final MasterRecord team;
  final VoidCallback onChanged;

  const TeamStatusControl(this.team, {super.key, required this.onChanged});

  @override
  State<TeamStatusControl> createState() => _TeamStatusControlState();
}

class _TeamStatusControlState extends State<TeamStatusControl> {
  bool _busy = false;

  Future<void> _change(String status) async {
    setState(() => _busy = true);
    try {
      final team = await api.patch(
        '/$kTeamsResource/${widget.team['id']}/op-status',
        {'opStatus': status},
      );
      showToast('${team['name']}: ${labelOf(kTeamStatuses, team['opStatus'])}');
      widget.onChanged();
    } catch (e) {
      showToast(errorDetail(e), kind: ToastKind.error);
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final team = widget.team;
    final String status = team['opStatus'];
    final label = labelOf(kTeamStatuses, status);
    final badge = StatusBadge(label, tone: kTeamStatusTones[status]!);
    final canChange =
        team['isActive'] &&
        context.watch<Session>().can('$kTeamsResource:edit');
    if (!canChange) {
      return Tooltip(message: teamStatusSince(team), child: badge);
    }
    return AppMenu(
      width: kTeamStatusMenuWidth,
      items: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: MutedText(teamStatusSince(team), style: kTextXs),
        ),
        const AppMenuDivider(),
        for (final option in kTeamStatuses)
          AppMenuItem(
            option.label,
            description: option.description,
            onPressed: option.value == status
                ? null
                : () => _change(option.value),
          ),
      ],
      builder: (context, toggle) => Semantics(
        button: true,
        label: 'Team status: $label. Change status',
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _busy ? null : toggle,
          child: Opacity(
            opacity: _busy ? 0.6 : 1,
            // Wider and higher than the badge, for a finger
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: kTeamTapHeight),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 2,
                children: [
                  Flexible(child: badge),
                  Icon(
                    LucideIcons.chevronDown,
                    size: 14,
                    color: context.colors.mutedForeground,
                  ),
                  const SizedBox(width: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
