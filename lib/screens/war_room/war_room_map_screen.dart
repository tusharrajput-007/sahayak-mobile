import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/layout/brand_mark.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/components/skeleton.dart';
import 'package:sahayak_mobile/components/states.dart';
import 'package:sahayak_mobile/models/war_room.dart';
import 'package:sahayak_mobile/screens/war_room/district_map.dart';
import 'package:sahayak_mobile/screens/war_room/light_map.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_constants.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_query.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// Shown instead of an operation center the user has no part in.
const kNotYourWarRoom = EmptyState(
  title: 'Not your War Room',
  description:
      'You are not part of this operation center. Its SitReps are under SitReps; '
      'switch the operation center at the top for the others.',
);

/// The map alone over the whole screen. A tap only highlights a district.
class WarRoomMapScreen extends StatefulWidget {
  final String incidentId;

  const WarRoomMapScreen({super.key, required this.incidentId});

  @override
  State<WarRoomMapScreen> createState() => _WarRoomMapScreenState();
}

class _WarRoomMapScreenState extends State<WarRoomMapScreen> {
  late final _query = WarRoomQuery(
    () => (incidentId: widget.incidentId, districtId: null),
  );
  String? _districtId;

  bool get _isWide => MediaQuery.sizeOf(context).width >= kWideScreen;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListenableBuilder(
        listenable: _query,
        builder: (context, _) {
          final warRoom = _query.error == null ? _query.data : null;
          final edge = _isWide ? 12.0 : 8.0;
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(edge, edge, edge, 8),
                  child: _buildHeader(warRoom?.incident),
                ),
              ),
              // Scrolls only where the map would be too low, e.g. a phone on its side
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(edge, 0, edge, edge),
                  child: _buildBody(warRoom),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );

  Widget _buildHeader(WarRoomIncident? incident) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 8,
    children: [
      Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          AppIconButton(
            LucideIcons.arrowLeft,
            label: 'Back',
            size: kControlHeightSm,
            onPressed: () => Navigator.pop(context),
          ),
          const BrandMark(size: 28),
          Flexible(
            child: Semantics(
              header: true,
              child: Text(
                incident == null ? 'War Room map' : '${incident.name} · Map',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: kTextBase.semibold,
              ),
            ),
          ),
          if (_isWide && incident != null)
            MutedText(
              [?incident.code, incident.stateName].join(' · '),
              style: kTextXs,
            ),
        ],
      ),
      const LightMapSwitch(),
    ],
  );

  Widget _buildBody(WarRoom? warRoom) {
    if (_query.isLoading) return const Skeleton(height: double.infinity);
    if (warRoom == null) {
      return _query.isRefused
          ? kNotYourWarRoom
          : ErrorState(onRetry: _query.retry);
    }
    final incident = warRoom.incident;
    if (incident == null) {
      return const EmptyState(
        title: 'No active incident',
        description: 'When an operation center is open, its map shows here.',
      );
    }
    final selected = warRoom.districts.indexWhere((d) => d.id == _districtId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Expanded(
          child: DistrictMap(
            districts: warRoom.districts,
            level: incident.level,
            selectedId: _districtId,
            onSelect: (id) =>
                setState(() => _districtId = id == _districtId ? null : id),
            fitKey: incident.id,
          ),
        ),
        // As high as with the longest text from the start: a map that changes its size loses
        // the user's zoom
        IndexedStack(
          index: selected + 1,
          sizing: StackFit.passthrough,
          children: [
            _buildLegend(incident.level),
            for (final district in warRoom.districts)
              _buildLegend(incident.level, district),
          ],
        ),
      ],
    );
  }

  Widget _buildLegend(int level, [WarRoomDistrict? district]) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 8,
    runSpacing: 8,
    children: [
      MapLegend(level: level),
      if (district != null)
        Semantics(
          liveRegion: true,
          child: Text.rich(
            TextSpan(
              style: kTextSm,
              children: [
                TextSpan(
                  text: district.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(text: ' · ${district.summary}'),
              ],
            ),
          ),
        ),
    ],
  );
}
