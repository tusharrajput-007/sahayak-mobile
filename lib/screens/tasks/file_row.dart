import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// The box of one file in a list: icon, name and what comes after it.
class FileRow extends StatelessWidget {
  final String name;
  final Widget icon;

  /// Under the name.
  final Widget? below;
  final bool isError;
  final List<Widget> trailing;

  const FileRow(
    this.name, {
    super.key,
    this.icon = const Icon(LucideIcons.fileText),
    this.below,
    this.isError = false,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.only(left: 12),
      decoration: BoxDecoration(
        color: isError ? c.destructive.withValues(alpha: 0.05) : null,
        border: Border.all(
          color: isError ? c.destructive.withValues(alpha: 0.5) : c.border,
        ),
        borderRadius: BorderRadius.circular(kRadiusMd),
      ),
      child: Row(
        spacing: 8,
        children: [
          IconTheme.merge(
            data: IconThemeData(color: c.mutedForeground),
            child: icon,
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: kTextSm,
                  ),
                  ?below,
                ],
              ),
            ),
          ),
          ...trailing,
        ],
      ),
    );
  }
}
