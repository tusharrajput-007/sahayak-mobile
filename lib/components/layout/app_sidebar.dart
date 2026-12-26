import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/layout/brand_mark.dart';
import 'package:sahayak_mobile/components/layout/ist_clock.dart';
import 'package:sahayak_mobile/components/layout/user_menu.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/components/user_avatar.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/services/console.dart';
import 'package:sahayak_mobile/services/session.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// The menu that slides in from the left. Pages the user may not open are left out.
class AppSidebar extends StatelessWidget {
  /// The open page, to mark it.
  final String location;

  const AppSidebar({super.key, required this.location});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final frame = context.watch<Console>().frame;
    final user = session.user;
    if (user == null) return const SizedBox();
    final firstMaster = kMasterItems
        .where((m) => session.can(m.permission))
        .firstOrNull;

    void open(String path) {
      Navigator.pop(context);
      context.go(path);
    }

    return Material(
      color: context.colors.sidebar,
      child: DefaultTextStyle.merge(
        style: TextStyle(color: context.colors.sidebarForeground),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                onTap: () => open(kWarRoomPath),
                child: const Padding(
                  padding: EdgeInsets.all(16),
                  child: _TwoLines(
                    leading: BrandMark(),
                    title: kAppName,
                    subtitle: kAppFullName,
                    bold: true,
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    for (final MapEntry(key: label, value: items)
                        in kNavGroups.entries)
                      _Group(label, [
                        for (final item in items)
                          if (session.can(item.permission))
                            _MenuRow(
                              item.title,
                              icon: item.icon,
                              badge: navBadge(item, frame),
                              isOpen: item.isOpen(location),
                              onTap: () => open(item.path),
                            ),
                      ]),
                    if (firstMaster != null)
                      _Group('Administration', [
                        _MenuRow(
                          'Masters',
                          icon: LucideIcons.database,
                          isOpen: location.startsWith(kMastersPath),
                          onTap: () => open(firstMaster.path),
                        ),
                      ]),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: IstClock(),
              ),
              const Divider(),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: _TwoLines(
                        leading: UserAvatar(user.name),
                        title: user.name,
                        subtitle: user.designation ?? user.roleName,
                      ),
                    ),
                    _MenuRow(
                      'Log out',
                      icon: LucideIcons.logOut,
                      onTap: () => confirmLogout(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A picture with a name and a grey line under it.
class _TwoLines extends StatelessWidget {
  final Widget leading;
  final String title;
  final String subtitle;
  final bool bold;

  const _TwoLines({
    required this.leading,
    required this.title,
    required this.subtitle,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) => Row(
    spacing: 8,
    children: [
      leading,
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: bold ? kTextSm.semibold : kTextSm.medium,
            ),
            MutedText(subtitle, style: kTextXs),
          ],
        ),
      ),
    ],
  );
}

class _Group extends StatelessWidget {
  final String label;
  final List<Widget> rows;

  const _Group(this.label, this.rows);

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox();
    final color = context.colors.sidebarForeground.withValues(alpha: 0.7);
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(label, style: kTextXs.medium.colored(color)),
          ),
          ...rows,
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  final String title;
  final IconData icon;
  final String? badge;
  final bool isOpen;
  final VoidCallback onTap;

  const _MenuRow(
    this.title, {
    required this.icon,
    this.badge,
    this.isOpen = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container:
          true, // else a group's only row is read together with its title
      selected: isOpen,
      button: true,
      child: Material(
        color: isOpen ? c.sidebarAccent : Colors.transparent,
        borderRadius: BorderRadius.circular(kRadiusMd),
        child: InkWell(
          onTap: onTap,
          highlightColor: c.sidebarAccent,
          borderRadius: BorderRadius.circular(kRadiusMd),
          child: ConstrainedBox(
            // The website's rows are 32 high; a finger needs more
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                spacing: 8,
                children: [
                  Icon(icon, color: c.sidebarForeground),
                  Expanded(
                    child: Text(
                      title,
                      style: isOpen ? kTextSm.medium : kTextSm,
                    ),
                  ),
                  if (badge != null) _CountBadge(badge!),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  final String text;

  const _CountBadge(this.text);

  @override
  Widget build(BuildContext context) {
    final color = context.colors.destructive;
    return Container(
      constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(kRadiusMd),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: kTextXs.medium.tabular.colored(color),
      ),
    );
  }
}
