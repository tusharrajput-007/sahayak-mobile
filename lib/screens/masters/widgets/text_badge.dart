import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/format.dart';

/// A small grey label, e.g. a state of a department.
class TextBadge extends StatelessWidget {
  final String label;

  /// A frame instead of the grey fill.
  final bool outlined;

  /// Something after the text, e.g. a remove button.
  final Widget? trailing;

  const TextBadge(
    this.label, {
    super.key,
    this.outlined = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: EdgeInsets.only(
        left: 10,
        right: trailing == null ? 10 : 0,
        top: 2,
        bottom: 2,
      ),
      decoration: BoxDecoration(
        color: outlined ? null : c.muted,
        border: Border.all(color: outlined ? c.border : Colors.transparent),
        borderRadius: BorderRadius.circular(kRadiusMd),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label,
              style: kTextXs.colored(
                outlined ? c.foreground : c.accentForeground,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// A [TextBadge] with an x, for a value chosen in a form.
class RemovableBadge extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;

  const RemovableBadge(this.label, {super.key, required this.onRemove});

  @override
  Widget build(BuildContext context) => TextBadge(
    label,
    trailing: Semantics(
      button: true,
      label: 'Remove $label',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onRemove,
        child: Padding(
          // Wider and higher than the icon, for a finger
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Icon(
            LucideIcons.x,
            size: 12,
            color: context.colors.accentForeground.withValues(alpha: 0.7),
          ),
        ),
      ),
    ),
  );
}

/// The first [max] names as badges, then "+N" with the others in a tooltip.
class BadgeList extends StatelessWidget {
  final List<String> names;
  final int max;

  /// Follows the number of the names that are not shown, e.g. " more".
  final String moreSuffix;

  const BadgeList(
    this.names, {
    super.key,
    required this.max,
    this.moreSuffix = '',
  });

  @override
  Widget build(BuildContext context) {
    if (names.isEmpty) return const MutedText(kNoValue);
    final hidden = names.skip(max);
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        for (final name in names.take(max)) TextBadge(name),
        if (hidden.isNotEmpty)
          Tooltip(
            message: hidden.join(', '),
            triggerMode: TooltipTriggerMode.tap,
            child: TextBadge('+${hidden.length}$moreSuffix', outlined: true),
          ),
      ],
    );
  }
}
