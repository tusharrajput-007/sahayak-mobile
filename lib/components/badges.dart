import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/models/incident.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

enum Tone {
  success,
  neutral,
  info,
  warning,
  danger;

  /// Soft fill and text colour.
  (Color, Color) colors(AppColors c) => switch (this) {
    success => (c.successSoft, c.successSoftForeground),
    neutral => (c.muted, c.mutedForeground),
    info => (c.infoSoft, c.primary),
    warning => (c.warningSoft, c.warningSoftForeground),
    danger => (c.destructiveSoft, c.destructiveSoftForeground),
  };
}

/// A coloured pill with a dot, e.g. "● Enabled".
class StatusBadge extends StatelessWidget {
  final String label;
  final Tone tone;
  final bool dot;
  final double horizontalPadding;
  final double fontSize;

  const StatusBadge(
    this.label, {
    super.key,
    this.tone = Tone.neutral,
    this.dot = true,
    this.horizontalPadding = 10,
    this.fontSize = 12,
  });

  /// Enabled or Disabled.
  const StatusBadge.active(bool isActive, {super.key})
    : label = isActive ? 'Enabled' : 'Disabled',
      tone = isActive ? Tone.success : Tone.neutral,
      dot = true,
      horizontalPadding = 10,
      fontSize = 12;

  @override
  Widget build(BuildContext context) {
    final (fill, text) = tone.colors(context.colors);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 2),
      decoration: ShapeDecoration(color: fill, shape: const StadiumBorder()),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          if (dot)
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: text, shape: BoxShape.circle),
            ),
          Flexible(
            child: Text(
              label,
              style: kTextXs.medium.colored(text).copyWith(fontSize: fontSize),
            ),
          ),
        ],
      ),
    );
  }
}

// Yellow, orange, red: the fill colour, then the text in light and dark theme
const _levelColors = {
  1: (Color(0xFFEAB308), Color(0xFF854D0E), Color(0xFFFDE047)),
  2: (Color(0xFFF97316), Color(0xFF9A3412), Color(0xFFFDBA74)),
  3: (Color(0xFFEF4444), Color(0xFFB91C1C), Color(0xFFFCA5A5)),
};

/// "LEVEL 3 · ACTIVE"
class LevelBadge extends StatelessWidget {
  final int level;
  final String status;

  const LevelBadge({super.key, required this.level, required this.status});

  @override
  Widget build(BuildContext context) {
    final (base, light, dark) = _levelColors[level]!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: base.withValues(alpha: 0.15),
        border: Border.all(color: base.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(kRadiusMd),
      ),
      child: Text(
        levelBadgeText(level, status),
        style: TextStyle(
          fontSize: 11,
          height: 1.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.275,
          color: context.isDark ? dark : light,
        ),
      ),
    );
  }
}
