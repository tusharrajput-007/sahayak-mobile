import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_menu.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/screens/masters/resource_list_page.dart';
import 'package:sahayak_mobile/screens/masters/teams/rule_list.dart';
import 'package:sahayak_mobile/screens/masters/teams/team_status.dart';
import 'package:sahayak_mobile/screens/masters/teams/teams_constants.dart';
import 'package:sahayak_mobile/screens/masters/widgets/list_column.dart';
import 'package:sahayak_mobile/screens/masters/widgets/list_filter.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

class ResponseTeamsPage extends StatefulWidget {
  final NavItem item;

  const ResponseTeamsPage({super.key, required this.item});

  @override
  State<ResponseTeamsPage> createState() => _ResponseTeamsPageState();
}

class _ResponseTeamsPageState extends State<ResponseTeamsPage> {
  final _list = GlobalKey<ResourceListPageState>();

  late final _columns = [
    ListColumn(
      'name',
      'Team',
      (r) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(r['name']),
          if (r['teamType'] case final type?)
            MutedText(type['name'], style: kTextXs),
        ],
      ),
      place: ColumnPlace.title,
    ),
    textColumn(
      'state',
      'State',
      (r) => r['state']['name'],
      place: ColumnPlace.subtitle,
    ),
    ListColumn(
      'opStatus',
      'Team status',
      (r) =>
          TeamStatusControl(r, onChanged: () => _list.currentState?.refresh()),
    ),
    ListColumn('base', 'Base', _Base.new, sortable: false),
    ListColumn(
      'members',
      'Members',
      (r) => Tooltip(
        message: '${r['activeMembers']} active of ${r['totalMembers']}',
        child: Text('${r['activeMembers']}', style: kTextSm.tabular),
      ),
      sortable: false,
    ),
    nameColumn('lead', 'Lead', (r) => r['lead']?['name']),
    nameColumn(
      'reportsTo',
      'Reporting to',
      (r) => r['lead']?['reportsTo'],
      sortable: false,
    ),
    ListColumn(
      'rules',
      'Auto-notify rule',
      (r) => RuleList(r['rules']),
      sortable: false,
    ),
    statusColumn,
  ];

  static const _filters = [
    kStatusFilter,
    ListFilter(
      key: 'opStatus',
      label: 'Team status',
      allLabel: 'Any team status',
      options: kTeamStatuses,
    ),
    ListFilter(
      key: 'teamTypeId',
      label: 'Team type',
      allLabel: 'All team types',
      lookup: 'team-types',
    ),
    kStateFilter,
    ListFilter(
      key: 'disasterTypeId',
      label: 'Notified for',
      allLabel: 'Any disaster',
      lookup: 'disaster-types',
    ),
  ];

  void _open(MasterRecord team) => context.go('$kTeamsPagePath/${team['id']}');

  @override
  Widget build(BuildContext context) => ResourceListPage(
    key: _list,
    item: widget.item,
    resource: kTeamsResource,
    description: 'Teams of a state with their type, base, status, lead, members and auto-notify rules. Teams whose rule matches an incident are notified when an operation center opens.',
    columns: _columns,
    filters: _filters,
    searchHint: 'Search team, state, type, lead or base…',
    addLabel: 'Add Team',
    emptyTitle: 'No response teams yet',
    emptyDescription: 'Add a team for a state, pick its lead and members, and say when it is called.',
    disableText: kTeamDisableText,
    refreshOn: isTeamEvent,
    onOpenForm: (team) => context.go(
      team == null
          ? '$kTeamsPagePath/new'
          : '$kTeamsPagePath/${team['id']}/edit',
    ),
    onRowTap: _open,
    extraActions: (team) => [
      AppMenuItem(
        'View members',
        icon: LucideIcons.usersRound,
        onPressed: () => _open(team),
      ),
    ],
  );
}

/// Where the team waits, and whether that place is on the map.
class _Base extends StatelessWidget {
  final MasterRecord team;

  const _Base(this.team);

  @override
  Widget build(BuildContext context) {
    final String? name = team['baseName'];
    final isPinned = team['baseLat'] != null;
    if (name == null && !isPinned) return const MutedText('Not set');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name ?? 'Pinned on map'),
        if (!isPinned)
          Text(
            'Not on the map',
            style: kTextXs.colored(context.colors.warningSoftForeground),
          ),
      ],
    );
  }
}
