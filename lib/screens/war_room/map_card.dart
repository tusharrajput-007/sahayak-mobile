import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_card.dart';
import 'package:sahayak_mobile/models/war_room.dart';
import 'package:sahayak_mobile/screens/war_room/district_map.dart';
import 'package:sahayak_mobile/screens/war_room/light_map.dart';
import 'package:sahayak_mobile/screens/war_room/panel_widgets.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_constants.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_map_screen.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

class MapCard extends StatelessWidget {
  final WarRoomIncident incident;
  final List<WarRoomDistrict> districts;
  final String? selectedId;
  final ValueChanged<String> onSelect;

  const MapCard({
    super.key,
    required this.incident,
    required this.districts,
    required this.selectedId,
    required this.onSelect,
  });

  // Over the whole app, without header and menu
  void _openFullPage(BuildContext context) =>
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<void>(
          builder: (_) => WarRoomMapScreen(incidentId: incident.id),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= kWideScreen;
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Semantics(
                header: true,
                child: Text('Map', style: kTextSm.semibold),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  const Flexible(child: LightMapSwitch()),
                  AppButton(
                    'Full page',
                    icon: LucideIcons.externalLink,
                    kind: ButtonKind.outline,
                    size: ButtonSize.tiny,
                    padded: true,
                    onPressed: () => _openFullPage(context),
                  ),
                ],
              ),
            ],
          ),
          DistrictMap(
            districts: districts,
            level: incident.level,
            selectedId: selectedId,
            onSelect: onSelect,
            fitKey: incident.id,
            intro: true,
            height: isWide ? kMapHeightWide : kMapHeight,
          ),
          MapLegend(level: incident.level),
          ScrollBox(
            maxHeight: kDistrictButtonsHeight,
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final district in districts)
                  if (district.affected)
                    _DistrictButton(
                      district,
                      isSelected: district.id == selectedId,
                      onPressed: () => onSelect(district.id),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// An affected district with the number of its open tasks, red when some are late.
class _DistrictButton extends StatelessWidget {
  final WarRoomDistrict district;
  final bool isSelected;
  final VoidCallback onPressed;

  const _DistrictButton(
    this.district, {
    required this.isSelected,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isLate = district.overdueTasks > 0;
    return Semantics(
      selected: isSelected,
      child: TextButton(
        onPressed: onPressed,
        style:
            buttonStyle(
              c,
              isSelected ? ButtonKind.primary : ButtonKind.outline,
              enabled: true,
            ).copyWith(
              // Higher than the website's 28, for the finger
              minimumSize: const WidgetStatePropertyAll(
                Size(0, kControlHeight),
              ),
              padding: const WidgetStatePropertyAll(
                EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              ),
              textStyle: WidgetStatePropertyAll(
                kTextXs.medium.copyWith(fontFamily: 'Inter'),
              ),
            ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            Flexible(child: Text(district.name)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: isLate ? c.destructiveSoft : c.muted,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '${district.openTasks}',
                style: (isLate ? kTextXs.semibold : kTextXs).tabular.colored(
                  isLate ? c.destructiveSoftForeground : c.mutedForeground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
