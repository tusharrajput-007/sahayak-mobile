import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/app_card.dart';
import 'package:sahayak_mobile/components/forms/selects.dart';
import 'package:sahayak_mobile/components/layout/app_page.dart';
import 'package:sahayak_mobile/components/skeleton.dart';
import 'package:sahayak_mobile/components/states.dart';
import 'package:sahayak_mobile/models/incident.dart';
import 'package:sahayak_mobile/models/option.dart';
import 'package:sahayak_mobile/models/war_room.dart';
import 'package:sahayak_mobile/screens/war_room/attention_list.dart';
import 'package:sahayak_mobile/screens/war_room/district_panel.dart';
import 'package:sahayak_mobile/screens/war_room/emergency_call_line.dart';
import 'package:sahayak_mobile/screens/war_room/key_numbers.dart';
import 'package:sahayak_mobile/screens/war_room/light_map.dart';
import 'package:sahayak_mobile/screens/war_room/map_card.dart';
import 'package:sahayak_mobile/screens/war_room/name_card.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_constants.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_map_screen.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_panels.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_query.dart';
import 'package:sahayak_mobile/services/console.dart';

/// The live picture of the header's operation center, refreshed every 10 seconds.
class WarRoomScreen extends StatefulWidget {
  const WarRoomScreen({super.key});

  @override
  State<WarRoomScreen> createState() => _WarRoomScreenState();
}

class _WarRoomScreenState extends State<WarRoomScreen> {
  WarRoomQuery? _query;
  String? _incidentId;

  /// Selected on the map, with a button or in the list above the numbers.
  String? _districtId;

  @override
  void initState() {
    super.initState();
    loadLightMap();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final console = context.watch<Console>();
    if (console.isLoading) return;
    final incidentId = console.incident?.id;
    if (_query != null && incidentId == _incidentId) return;
    _incidentId = incidentId;
    _districtId = null; // it belongs to the old operation center
    if (_query == null) {
      _query = WarRoomQuery(
        () => (incidentId: _incidentId, districtId: _districtId),
      );
    } else if (_query!.error != null) {
      _query!.reload(); // the error was about the old operation center
    } else {
      _query!.refresh();
    }
  }

  @override
  void dispose() {
    _query?.dispose();
    super.dispose();
  }

  void _selectDistrict(String? id) {
    setState(() => _districtId = id);
    _query!.refresh();
  }

  void _toggleDistrict(String id) =>
      _selectDistrict(id == _districtId ? null : id);

  /// After an action that the header shows too.
  void _refreshAll() {
    if (!mounted) return;
    context.read<Console>().refresh();
    _query!.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final query = _query;
    if (query == null) return AppPage(children: _loading);
    return ListenableBuilder(
      listenable: query,
      builder: (context, _) => AppPage(children: _buildPage(query)),
    );
  }

  List<Widget> _buildPage(WarRoomQuery query) {
    if (query.isLoading) return _loading;
    if (_incidentId != null && query.isRefused) {
      return const [
        _header,
        AppCard(padding: EdgeInsets.all(24), child: kNotYourWarRoom),
      ];
    }
    if (query.error != null) {
      return [
        _header,
        AppCard(
          padding: EdgeInsets.zero,
          child: ErrorState(onRetry: query.retry),
        ),
      ];
    }
    final warRoom = query.data!;
    final incident = warRoom.incident;
    return incident == null
        ? _buildNoIncident(warRoom)
        : [_buildIncident(warRoom, incident)];
  }

  static const _header = PageHeader(
    title: 'War Room',
    description: 'The live picture of the incident.',
  );

  static const _loading = [
    _header,
    Skeleton(height: 80),
    SizedBox(height: 16),
    Skeleton(height: 384),
  ];

  List<Widget> _buildNoIncident(WarRoom warRoom) {
    final canOpen = warRoom.can.openIncident;
    return [
      _header,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          AppCard(
            padding: EdgeInsets.zero,
            child: EmptyState(
              icon: canOpen ? LucideIcons.siren : LucideIcons.shieldCheck,
              title: 'No active incident',
              description: canOpen
                  ? 'When a disaster strikes, use Create operation center at the '
                        'top of the menu to notify everyone.'
                  : 'When an operation center is created, it shows here.',
            ),
          ),
          PastIncidents(warRoom.pastIncidents),
          if (warRoom.attention.isNotEmpty) _buildAttention(warRoom),
        ],
      ),
    ];
  }

  Widget _buildAttention(WarRoom warRoom) => AttentionList(
    items: warRoom.attention,
    can: warRoom.can,
    onChanged: _refreshAll,
  );

  Widget _buildIncident(WarRoom warRoom, WarRoomIncident incident) {
    final Incident? current = context.read<Console>().incident;
    final call = warRoom.emergencyCall;
    final numbers = warRoom.numbers;
    final help = warRoom.helpRequests;
    final districtId = _districtId;
    final attention = _buildAttention(warRoom);
    final helpAndFeed = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        if (help != null) HelpRequestsCard(help),
        LiveFeed(warRoom.feed),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        NameCard(
          incident: incident,
          can: warRoom.can,
          current: current,
          onChanged: _refreshAll,
        ),
        MapCard(
          incident: incident,
          districts: warRoom.districts,
          selectedId: districtId,
          onSelect: _toggleDistrict,
        ),
        if (call != null)
          EmergencyCallLine(
            call: call,
            incidentId: incident.id,
            canRecall: warRoom.can.recall,
            onChanged: _refreshAll,
          ),
        if (numbers != null)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              _DistrictSelect(
                districts: warRoom.districts,
                selectedId: districtId,
                onSelect: _selectDistrict,
              ),
              KeyNumbers(numbers),
            ],
          ),
        if (districtId != null)
          DistrictPanel(
            key: ValueKey((incident.id, districtId)),
            incidentId: incident.id,
            districtId: districtId,
            incident: current,
            onClose: () => _selectDistrict(null),
            onChanged: _refreshAll,
          ),
        if (MediaQuery.sizeOf(context).width >= kTwoColumns)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 16,
            children: [
              Expanded(child: attention),
              Expanded(child: helpAndFeed),
            ],
          )
        else ...[
          attention,
          helpAndFeed,
        ],
      ],
    );
  }
}

/// Which district the key numbers are for.
class _DistrictSelect extends StatelessWidget {
  final List<WarRoomDistrict> districts;
  final String? selectedId;
  final ValueChanged<String?> onSelect;

  const _DistrictSelect({
    required this.districts,
    required this.selectedId,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: SizedBox(
      width: 224,
      child: Semantics(
        label: 'Key numbers for',
        child: AppSelect(
          value: selectedId ?? '',
          options: [
            const Option('', 'All districts'),
            for (final d in districts)
              Option(d.id, d.affected ? d.name : '${d.name} (not affected)'),
          ],
          onChanged: (id) => onSelect(id.isEmpty ? null : id),
        ),
      ),
    ),
  );
}
