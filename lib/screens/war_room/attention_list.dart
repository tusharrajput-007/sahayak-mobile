import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/badges.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/models/war_room.dart';
import 'package:sahayak_mobile/screens/tasks/task_reminder.dart';
import 'package:sahayak_mobile/screens/war_room/panel_widgets.dart';
import 'package:sahayak_mobile/screens/war_room/reminders.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_constants.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_links.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// "Needs your attention": only things that need an action now.
class AttentionList extends StatefulWidget {
  final List<AttentionItem> items;
  final WarRoomCan can;

  /// After a reminder went out.
  final VoidCallback onChanged;

  const AttentionList({
    super.key,
    required this.items,
    required this.can,
    required this.onChanged,
  });

  @override
  State<AttentionList> createState() => _AttentionListState();
}

class _AttentionListState extends State<AttentionList> {
  final _actedAt = <String, DateTime>{};

  bool _isHidden(AttentionItem item) {
    final at = _actedAt[item.key];
    return at != null && DateTime.now().difference(at) < kAttentionHide;
  }

  bool _canAct(AttentionItem item) => switch (item.actionType) {
    'remind' => widget.can.remind,
    'recall' => widget.can.recall,
    _ => true,
  };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shown = [...widget.items.where((item) => !_isHidden(item))];
    return PanelCard(
      title: 'Needs your attention',
      trailing: Semantics(
        label: '${shown.length} waiting',
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: ShapeDecoration(
            color: shown.isEmpty ? c.muted : c.destructive,
            shape: const StadiumBorder(),
          ),
          child: Text(
            '${shown.length}',
            style: kTextXs.semibold.tabular.colored(
              shown.isEmpty ? c.mutedForeground : c.destructiveForeground,
            ),
          ),
        ),
      ),
      child: shown.isEmpty
          ? const PanelEmptyText('Nothing waiting for you.')
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final item in shown) ...[
                  if (item != shown.first)
                    const Padding(
                      padding: EdgeInsets.only(top: 4, bottom: 12),
                      child: Divider(),
                    ),
                  _AttentionRow(
                    key: ValueKey(item.key),
                    item: item,
                    canAct: _canAct(item),
                    onDone: () {
                      if (!mounted) return;
                      setState(() => _actedAt[item.key] = DateTime.now());
                      widget.onChanged();
                    },
                  ),
                ],
              ],
            ),
    );
  }
}

class _AttentionRow extends StatefulWidget {
  final AttentionItem item;
  final bool canAct;
  final VoidCallback onDone;

  const _AttentionRow({
    super.key,
    required this.item,
    required this.canAct,
    required this.onDone,
  });

  @override
  State<_AttentionRow> createState() => _AttentionRowState();
}

class _AttentionRowState extends State<_AttentionRow> {
  bool _isBusy = false;

  Future<void> _remind() async {
    final item = widget.item;
    final onDone = widget.onDone;
    setState(() => _isBusy = true);
    try {
      await switch (item.actionType) {
        'remind' => remindTaskOwner(
          item.actionTarget,
          sentText: (owner) => 'Reminder sent to $owner',
        ),
        'recall' => remindNotJoined(item.actionTarget),
        _ => remindLateDistricts(item.actionTarget),
      };
      onDone();
    } catch (e) {
      showErrorToast(e);
    }
    if (mounted) setState(() => _isBusy = false);
  }

  Widget _buildButton() {
    final item = widget.item;
    if (item.actionType == 'link') {
      return AppButton(
        item.actionLabel,
        kind: const {'HELP_JOB', 'HELP_REQUEST'}.contains(item.kind)
            ? ButtonKind.primary
            : ButtonKind.outline,
        size: ButtonSize.small,
        padded: true,
        onPressed: () => openHref(context, item.actionTarget),
      );
    }
    return AppButton(
      item.actionLabel,
      icon: LucideIcons.messageSquare,
      kind: const {'OVERDUE_TASK', 'SITREP_LATE'}.contains(item.kind)
          ? ButtonKind.destructive
          : ButtonKind.primary,
      size: ButtonSize.small,
      padded: true,
      busy: _isBusy,
      onPressed: _remind,
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final link = item.openHref;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SpacedPair(
          StatusBadge(
            item.typeLabel,
            tone: attentionTone(item.kind, item.typeLabel),
            dot: false,
            horizontalPadding: 8,
          ),
          Text(
            item.belongsTo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: kText2xs.colored(context.colors.mutedForeground),
          ),
        ),
        const SizedBox(height: 6),
        Text(item.title, style: kTextSm.medium.copyWith(height: 1.375)),
        const SizedBox(height: 6),
        MutedText(item.detail, style: kTextXs),
        // The room around the 32 px buttons is part of their touch area
        Wrap(
          spacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            // A role that may not remind does not see the button at all
            if (widget.canAct) _buildButton(),
            if (link != null)
              TextLink(
                kAttentionLinks[item.kind] ?? 'See who',
                onTap: () => openHref(context, link),
              ),
          ],
        ),
      ],
    );
  }
}
