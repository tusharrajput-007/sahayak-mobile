import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/models/suggestion.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/format.dart';

/// Asks the editor what to do with a change said later in the meeting.
class PendingNote extends StatelessWidget {
  final Suggestion item;
  final bool busy;
  final VoidCallback onApply;
  final VoidCallback onRemove;
  final VoidCallback onReject;
  final VoidCallback onKeep;

  const PendingNote(
    this.item, {
    super.key,
    required this.busy,
    required this.onApply,
    required this.onRemove,
    required this.onReject,
    required this.onKeep,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final change = item.pendingChange!;
    final line = change.line == null ? '' : ' (line ${change.line})';
    final what = change.isCancel ? 'this is no longer needed.' : 'a change.';
    final lines = [
      ...pendingDifferences(item),
      if (change.isCancel && item.task != null)
        'Its task ${item.task!.name} is still open: cancel it in Tasks if it '
            'is not needed.',
    ];

    AppButton button(
      String label,
      VoidCallback onPressed,
      ButtonKind kind, {
      IconData? icon,
      Color? color,
    }) => AppButton(
      label,
      icon: icon,
      color: color,
      kind: kind,
      size: ButtonSize.small,
      onPressed: busy ? null : onPressed,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: c.warningSoft,
        border: Border.all(color: c.warning.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(kRadiusMd),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              LucideIcons.messageSquareWarning,
              size: 14,
              color: c.warningSoftForeground,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                Text(
                  'Said later in the meeting$line: $what',
                  style: kTextXs.medium.colored(c.warningSoftForeground),
                ),
                for (final line in lines)
                  Text(line, style: kTextXs.colored(c.warningSoftForeground)),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (!change.isCancel)
                      button(
                        'Apply…',
                        onApply,
                        ButtonKind.primary,
                        icon: LucideIcons.pencil,
                      )
                    else if (!item.isApproved)
                      button(
                        'Reject',
                        onReject,
                        ButtonKind.destructive,
                        icon: LucideIcons.x,
                      )
                    else if (item.task == null)
                      button(
                        'Remove from minutes',
                        onRemove,
                        ButtonKind.destructive,
                        icon: LucideIcons.x,
                      ),
                    button(
                      change.isCancel ? 'Keep it' : 'Dismiss',
                      onKeep,
                      ButtonKind.outline,
                      color: c.warningSoftForeground,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// What the held change would make different.
List<String> pendingDifferences(Suggestion item) {
  final change = item.pendingChange;
  if (change == null || change.isCancel) return const [];
  final owner = change.owner;
  final dueAt = change.dueAt;
  return [
    if (change.text != item.text) '“${change.text}”',
    if (owner != null && owner.id != item.owner?.id) 'Owner: ${owner.name}',
    if (dueAt != null && dueAt != item.dueAt) 'Due: ${formatDateTime(dueAt)}',
  ];
}
