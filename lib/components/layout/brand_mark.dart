import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// The siren in a rounded square.
class BrandMark extends StatelessWidget {
  final double size;
  final Color? fill;
  final Color? iconColor;
  final Color? ring;

  const BrandMark({
    super.key,
    this.size = 32,
    this.fill,
    this.iconColor,
    this.ring,
  });

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: fill ?? context.colors.primary,
      border: ring == null ? null : Border.all(color: ring!),
      borderRadius: BorderRadius.circular(kRadiusLg),
    ),
    child: Icon(
      LucideIcons.siren,
      size: size * 0.55,
      color: iconColor ?? context.colors.primaryForeground,
    ),
  );
}
