import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// A chosen person with an x: filled for members, outlined for guests.
class RemovableChip extends StatelessWidget {
  final String label;
  final String? note;
  final String removeLabel;
  final bool outlined;
  final VoidCallback onRemove;

  const RemovableChip({
    super.key,
    required this.label,
    this.note,
    required this.removeLabel,
    this.outlined = false,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.only(left: 10),
      decoration: BoxDecoration(
        color: outlined ? null : c.muted,
        border: Border.all(color: outlined ? c.border : Colors.transparent),
        borderRadius: BorderRadius.circular(kRadiusMd),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text.rich(
              TextSpan(
                text: label,
                children: [
                  if (note != null)
                    TextSpan(
                      text: ' · $note',
                      style: TextStyle(color: c.mutedForeground),
                    ),
                ],
              ),
              style: kTextXs,
            ),
          ),
          Semantics(
            button: true,
            label: removeLabel,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onRemove,
              // Taller than the website's chip, so a finger can hit the x
              child: const SizedBox(
                width: 36,
                height: kControlHeightSm,
                child: Icon(LucideIcons.x, size: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
