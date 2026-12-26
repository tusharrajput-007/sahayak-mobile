import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_menu.dart';
import 'package:sahayak_mobile/components/skeleton.dart';
import 'package:sahayak_mobile/models/incident.dart';
import 'package:sahayak_mobile/services/console.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// The operation center every page shows, and the menu to change it.
class IncidentSwitcher extends StatelessWidget {
  const IncidentSwitcher({super.key});

  @override
  Widget build(BuildContext context) {
    final console = context.watch<Console>();
    if (console.isLoading) return const Skeleton(height: 24, width: 160);

    final incident = console.incident;
    if (incident == null) {
      return Text(
        'No active incident',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: kTextSm.medium.colored(context.colors.mutedForeground),
      );
    }
    return AppMenu(
      width: 288,
      items: [
        const AppMenuLabel('Incidents'),
        const AppMenuDivider(),
        for (final item in console.incidents)
          AppMenuItem(
            item.name,
            description:
                '${item.code} · ${item.stateName} · '
                '${levelBadgeText(item.level, item.status)} · ${item.dayText}',
            selected: item.id == incident.id,
            onPressed: () => console.select(item.id),
          ),
      ],
      builder: (context, toggle) => Semantics(
        hint: 'Switch incident',
        child: TextButton(
          onPressed: toggle,
          style: buttonStyle(context.colors, ButtonKind.ghost, enabled: true)
              .copyWith(
                padding: const WidgetStatePropertyAll(
                  EdgeInsets.symmetric(horizontal: 8),
                ),
                minimumSize: const WidgetStatePropertyAll(Size(0, kTapSize)),
              ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Flexible(
                child: Text(
                  incident.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: kTextXs.medium.copyWith(fontFamily: 'Inter'),
                ),
              ),
              const Opacity(
                opacity: 0.6,
                child: Icon(LucideIcons.chevronsUpDown, size: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
