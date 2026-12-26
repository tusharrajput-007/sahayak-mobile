import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/services/session.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// One tab per master the user may see, scrolling sideways. The banner of the AppPage of every
/// Masters page.
class MastersTabs extends StatefulWidget {
  const MastersTabs({super.key});

  @override
  State<MastersTabs> createState() => _MastersTabsState();
}

class _MastersTabsState extends State<MastersTabs> {
  final _openTab = GlobalKey();

  @override
  void initState() {
    super.initState();
    // Bring the open tab to the middle of the strip
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final tab = _openTab.currentContext;
      if (tab != null) Scrollable.ensureVisible(tab, alignment: 0.5);
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final location = GoRouterState.of(context).matchedLocation;
    final tabs = kMasterItems.where((m) => session.can(m.permission)).toList();
    if (tabs.length < 2) return const SizedBox();

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: kPagePadding.left),
          child: Container(
            constraints: BoxConstraints(
              minWidth: constraints.maxWidth - kPagePadding.horizontal,
            ),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: context.colors.border)),
            ),
            child: Row(
              spacing: 4,
              children: [
                for (final tab in tabs)
                  _Tab(
                    key: tab.isOpen(location) ? _openTab : null,
                    item: tab,
                    isOpen: tab.isOpen(location),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  final NavItem item;
  final bool isOpen;

  const _Tab({super.key, required this.item, required this.isOpen});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = isOpen ? c.foreground : c.mutedForeground;
    return Semantics(
      selected: isOpen,
      child: InkWell(
        onTap: () => context.go(item.path),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                width: 2,
                color: isOpen ? c.primary : Colors.transparent,
              ),
            ),
          ),
          child: Row(
            spacing: 6,
            children: [
              Icon(item.icon, color: color),
              Text(
                item.title,
                style: (isOpen ? kTextSm.medium : kTextSm).colored(color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
