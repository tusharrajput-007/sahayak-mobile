import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// "← Response Teams" above the title of a page one level down.
class BackLink extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const BackLink(this.label, {super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final color = context.colors.mutedForeground;
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        // The button's text starts at the page's edge
        child: Transform.translate(
          offset: const Offset(-8, 0),
          child: IconTheme.merge(
            data: IconThemeData(color: color),
            child: TextButton.icon(
              onPressed: onPressed,
              icon: Icon(LucideIcons.arrowLeft, size: 16, color: color),
              label: Text(label, style: kTextXs.medium.colored(color)),
              style:
                  buttonStyle(
                    context.colors,
                    ButtonKind.ghost,
                    enabled: true,
                  ).copyWith(
                    padding: const WidgetStatePropertyAll(
                      EdgeInsets.symmetric(horizontal: 12),
                    ),
                    minimumSize: const WidgetStatePropertyAll(
                      Size(0, kControlHeight),
                    ),
                  ),
            ),
          ),
        ),
      ),
    );
  }
}
