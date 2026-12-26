import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_menu.dart';
import 'package:sahayak_mobile/services/theme_controller.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';

const _themes = {
  ThemeMode.light: ('Light', LucideIcons.sun),
  ThemeMode.dark: ('Dark', LucideIcons.moon),
  ThemeMode.system: ('System', LucideIcons.monitor),
};

/// Light, Dark or System; also on the login page.
class ThemeMenu extends StatelessWidget {
  final Color? iconColor;

  const ThemeMenu({super.key, this.iconColor});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeController>();
    return AppMenu(
      width: 144,
      alignEnd: true,
      items: [
        for (final MapEntry(key: mode, value: (label, icon)) in _themes.entries)
          AppMenuItem(
            label,
            icon: icon,
            selected: mode == theme.mode,
            onPressed: () => theme.choose(mode),
          ),
      ],
      builder: (context, toggle) => AppIconButton(
        context.isDark ? LucideIcons.moon : LucideIcons.sun,
        label: 'Theme',
        color: iconColor,
        onPressed: toggle,
      ),
    );
  }
}
