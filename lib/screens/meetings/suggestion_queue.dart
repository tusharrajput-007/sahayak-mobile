import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/models/meeting.dart';
import 'package:sahayak_mobile/models/suggestion.dart';
import 'package:sahayak_mobile/screens/meetings/meetings_constants.dart';
import 'package:sahayak_mobile/screens/meetings/scroll_box.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/format.dart';

/// What waits for the editor. Everyone else sees only how many and why they cannot decide.
class SuggestionQueue extends StatelessWidget {
  final MeetingRoom room;
  final bool busy;
  final ValueChanged<Suggestion> onApprove;
  final ValueChanged<Suggestion> onEdit;
  final ValueChanged<Suggestion> onReject;
  final Widget? Function(Suggestion item) pendingNote;

  const SuggestionQueue({
    super.key,
    required this.room,
    required this.busy,
    required this.onApprove,
    required this.onEdit,
    required this.onReject,
    required this.pendingNote,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final items = room.suggestions;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.primary.withValues(alpha: 0.05),
        border: Border.all(color: c.primary.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(kRadiusLg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Semantics(
            header: true,
            child: Text.rich(
              TextSpan(
                text: 'Suggestions ',
                style: kTextSm.semibold,
                children: [
                  TextSpan(
                    text: '(${items.length})',
                    style: TextStyle(color: c.mutedForeground),
                  ),
                ],
              ),
            ),
          ),
          if (room.can('review'))
            ScrollBox(
              maxHeight: kInnerListMaxHeight,
              builder: (context, physics) => SingleChildScrollView(
                physics: physics,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [for (final item in items) _card(context, item)],
                ),
              ),
            )
          else
            MutedText(
              room.reviewReason ?? 'Waiting for the editor.',
              style: kTextXs,
            ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, Suggestion item) {
    final c = context.colors;
    final note = pendingNote(item);
    final kind = kSuggestionKindLabels[item.kind];
    final origin = kSuggestionOriginLabels[item.origin];
    return Container(
      key: ValueKey(item.id),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: c.background,
        borderRadius: BorderRadius.circular(kRadiusMd),
        boxShadow: kShadowSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          Text(
            '$kind · $origin'.toUpperCase(),
            style: kTextXs.medium
                .colored(c.mutedForeground)
                .copyWith(letterSpacing: 0.3),
          ),
          Text(item.text, style: kTextSm.copyWith(height: 1.375)),
          if (item.isAction) MutedText(_ownerAndDue(item), style: kTextXs),
          ?note,
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                AppButton(
                  'Approve',
                  icon: LucideIcons.check,
                  size: ButtonSize.small,
                  onPressed: busy ? null : () => onApprove(item),
                ),
                AppButton(
                  'Edit…',
                  icon: LucideIcons.pencil,
                  kind: ButtonKind.outline,
                  size: ButtonSize.small,
                  onPressed: busy ? null : () => onEdit(item),
                ),
                AppButton(
                  'Reject',
                  icon: LucideIcons.x,
                  kind: ButtonKind.ghost,
                  size: ButtonSize.small,
                  color: c.destructive,
                  onPressed: busy ? null : () => onReject(item),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _ownerAndDue(Suggestion item) {
    final heard = item.heardOwner;
    final owner =
        item.owner?.name ??
        (heard == null ? 'No owner' : '“$heard” (not matched)');
    final due = item.dueAt == null
        ? 'no due time'
        : 'due ${formatDateTime(item.dueAt)}';
    return '$owner · $due';
  }
}
