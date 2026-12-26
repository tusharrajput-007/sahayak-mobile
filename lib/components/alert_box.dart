import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// The red box above the buttons of a form or dialog, for an error that belongs to no field.
class ErrorAlert extends StatelessWidget {
  final String message;

  const ErrorAlert(this.message, {super.key});

  @override
  Widget build(BuildContext context) {
    final color = context.colors.destructive;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(
            color: context.isDark ? color : color.withValues(alpha: 0.5),
          ),
          borderRadius: BorderRadius.circular(kRadiusLg),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(LucideIcons.circleAlert, color: color),
            ),
            Expanded(child: Text(message, style: kTextSm.colored(color))),
          ],
        ),
      ),
    );
  }
}
