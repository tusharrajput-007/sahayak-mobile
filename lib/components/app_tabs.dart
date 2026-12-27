import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// Tabs in one grey track; the open one looks raised.
class AppTabs extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;
  final TextStyle textStyle;

  /// Equally wide tabs over the whole width.
  final bool isWide;

  const AppTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
    this.textStyle = kTextSm,
    this.isWide = false,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: context.colors.muted,
      borderRadius: BorderRadius.circular(kRadiusLg),
    ),
    child: Row(
      mainAxisSize: isWide ? MainAxisSize.max : MainAxisSize.min,
      children: [
        for (final (index, label) in labels.indexed)
          Flexible(
            fit: isWide ? FlexFit.tight : FlexFit.loose,
            child: _tab(context, index, label),
          ),
      ],
    ),
  );

  Widget _tab(BuildContext context, int index, String label) {
    final c = context.colors;
    final isOpen = index == selected;
    return Semantics(
      selected: isOpen,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(index),
        child: AnimatedContainer(
          duration: kFast,
          constraints: const BoxConstraints(minHeight: 28),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: isOpen ? c.background : c.muted,
            borderRadius: BorderRadius.circular(kRadiusMd),
            boxShadow: isOpen ? kShadowSm : null,
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textStyle.medium.colored(
                isOpen ? c.foreground : c.mutedForeground,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
