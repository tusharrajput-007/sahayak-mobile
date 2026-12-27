import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/models/suggestion.dart';
import 'package:sahayak_mobile/screens/meetings/meetings_constants.dart';
import 'package:sahayak_mobile/screens/tasks/task_sheets.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/format.dart';

/// An approved decision or action item.
class MinutesItem extends StatelessWidget {
  final Suggestion item;

  /// Null for everyone but the editor.
  final VoidCallback? onEdit;

  /// Null hides "Convert to task".
  final VoidCallback? onConvert;
  final Widget? pendingNote;

  const MinutesItem(
    this.item, {
    super.key,
    required this.onEdit,
    required this.onConvert,
    required this.pendingNote,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final problem = item.conversionProblem;
    final task = item.task;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: c.border),
        borderRadius: BorderRadius.circular(kRadiusMd),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 2,
              children: [
                Padding(
                  padding: EdgeInsets.only(right: onEdit == null ? 0 : 32),
                  child: Text(
                    item.text,
                    style: kTextSm.copyWith(height: 1.375),
                  ),
                ),
                if (item.origin == 'MANUAL')
                  MutedText(
                    kSuggestionOriginLabels['MANUAL']!,
                    style: kTextXs.copyWith(fontSize: 11),
                  ),
                if (item.isAction) _ownerAndDue(c),
                if (problem != null)
                  Text(
                    problem,
                    style: kTextXs.colored(c.warningSoftForeground),
                  ),
                if (task != null)
                  _TaskLink(task.name, () => openTask(context, task.id))
                else if (onConvert != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: AppButton(
                        'Convert to task',
                        icon: LucideIcons.clipboardList,
                        kind: ButtonKind.outline,
                        size: ButtonSize.small,
                        onPressed: problem == null ? onConvert : null,
                      ),
                    ),
                  ),
                if (pendingNote != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: pendingNote,
                  ),
              ],
            ),
          ),
          if (onEdit != null)
            Positioned(
              // The touch area is 10 px larger on each side than the button
              top: -6,
              right: -6,
              child: AppIconButton(
                LucideIcons.pencil,
                label: 'Edit item',
                size: 28,
                iconSize: 14,
                onPressed: onEdit,
              ),
            ),
        ],
      ),
    );
  }

  Widget _ownerAndDue(AppColors c) {
    final red = TextStyle(color: c.destructive);
    final owner = item.owner;
    return Text.rich(
      TextSpan(
        style: kTextXs.colored(c.mutedForeground),
        children: [
          TextSpan(
            text: owner?.name ?? 'No owner',
            style: owner == null ? red : null,
          ),
          const TextSpan(text: ' · '),
          TextSpan(
            text: item.dueAt == null
                ? 'no due time'
                : 'due ${formatDateTime(item.dueAt)}',
            style: item.dueAt == null ? red : null,
          ),
          if (item.district != null)
            TextSpan(text: ' · ${item.district!.name}'),
        ],
      ),
    );
  }
}

class _TaskLink extends StatelessWidget {
  final String code;
  final VoidCallback onTap;

  const _TaskLink(this.code, this.onTap);

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: AppButton(
      'Task $code',
      icon: LucideIcons.clipboardList,
      kind: ButtonKind.link,
      size: ButtonSize.small,
      onPressed: onTap,
    ),
  );
}
