import 'dart:ui';

import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_sheet.dart';
import 'package:sahayak_mobile/components/layout/app_sidebar.dart';
import 'package:sahayak_mobile/components/layout/incident_switcher.dart';
import 'package:sahayak_mobile/components/layout/network_status.dart';
import 'package:sahayak_mobile/components/layout/theme_menu.dart';
import 'package:sahayak_mobile/components/layout/user_menu.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// The frame around every page after login: header and menu.
class AppShell extends StatelessWidget {
  final String location;
  final Widget child;

  const AppShell({super.key, required this.location, required this.child});

  @override
  Widget build(BuildContext context) => PopScope(
    // The back button goes to the War Room first and leaves the app from there
    canPop: location == kWarRoomPath,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) context.go(kWarRoomPath);
    },
    child: Scaffold(
      extendBodyBehindAppBar: true,
      appBar: _Header(location: location),
      body: child,
    ),
  );
}

class _Header extends StatelessWidget implements PreferredSizeWidget {
  final String location;

  const _Header({required this.location});

  @override
  Size get preferredSize => const Size.fromHeight(kHeaderHeight);

  @override
  Widget build(BuildContext context) => ClipRect(
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.colors.background.withValues(alpha: 0.8),
          border: Border(bottom: BorderSide(color: context.colors.border)),
        ),
        child: SafeArea(
          bottom: false,
          child: SizedBox(
            height: kHeaderHeight,
            child: Row(
              children: [
                AppIconButton(
                  LucideIcons.panelLeft,
                  label: 'Toggle sidebar',
                  size: 28,
                  onPressed: () => showAppSheet<void>(
                    context,
                    (_) => AppSidebar(location: location),
                    width: kSidebarWidth,
                    fromLeft: true,
                  ),
                ),
                const Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: IncidentSwitcher(),
                  ),
                ),
                const NetworkStatus(),
                const ThemeMenu(),
                const UserMenu(),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
