import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/utils/format.dart';

// Fill and text in light theme, then in dark theme
const _tints = [
  (0xFFDBEAFE, 0xFF1E40AF, 0xFF172554, 0xFFBFDBFE), // blue
  (0xFFD1FAE5, 0xFF065F46, 0xFF022C22, 0xFFA7F3D0), // emerald
  (0xFFFEF3C7, 0xFF92400E, 0xFF451A03, 0xFFFDE68A), // amber
  (0xFFFFE4E6, 0xFF9F1239, 0xFF4C0519, 0xFFFECDD3), // rose
  (0xFFEDE9FE, 0xFF5B21B6, 0xFF2E1065, 0xFFDDD6FE), // violet
  (0xFFCFFAFE, 0xFF155E75, 0xFF083344, 0xFFA5F3FC), // cyan
  (0xFFFFEDD5, 0xFF9A3412, 0xFF431407, 0xFFFED7AA), // orange
  (0xFFCCFBF1, 0xFF115E59, 0xFF042F2E, 0xFF99F6E4), // teal
];

/// The website's hash, so a person has the same colour in both.
int avatarTint(String name) =>
    name.codeUnits.fold(0, (h, unit) => (h * 31 + unit) & 0xFFFFFFFF) %
    _tints.length;

/// Initials in a coloured circle: 28 in lists, 32 in the shell, 48 on detail pages.
class UserAvatar extends StatelessWidget {
  final String name;
  final double size;

  const UserAvatar(this.name, {super.key, this.size = 32});

  @override
  Widget build(BuildContext context) {
    final (fill, text, darkFill, darkText) = _tints[avatarTint(name)];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Color(context.isDark ? darkFill : fill),
        shape: BoxShape.circle,
      ),
      child: Text(
        initials(name),
        textScaler: TextScaler.noScaling, // the circle does not grow
        style: TextStyle(
          fontSize: size == 48 ? 16 : (size == 28 ? 11 : 12),
          fontWeight: FontWeight.w600,
          color: Color(context.isDark ? darkText : text),
        ),
      ),
    );
  }
}
