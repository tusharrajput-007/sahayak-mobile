import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_card.dart';
import 'package:sahayak_mobile/components/badges.dart';
import 'package:sahayak_mobile/components/layout/app_page.dart';
import 'package:sahayak_mobile/components/layout/masters_tabs.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/components/skeleton.dart';
import 'package:sahayak_mobile/components/states.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/utils/format.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/screens/masters/resource_list_page.dart';
import 'package:sahayak_mobile/screens/masters/teams/add_members_sheet.dart';
import 'package:sahayak_mobile/screens/masters/teams/rule_list.dart';
import 'package:sahayak_mobile/screens/masters/teams/team_status.dart';
import 'package:sahayak_mobile/screens/masters/teams/teams_constants.dart';
import 'package:sahayak_mobile/screens/masters/widgets/back_link.dart';
import 'package:sahayak_mobile/screens/masters/widgets/list_column.dart';
import 'package:sahayak_mobile/screens/masters/widgets/list_filter.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/live_query.dart';
import 'package:sahayak_mobile/services/session.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/open_link.dart';

/// One team: its facts on a card, then the list of its members.
class TeamDetailPage extends StatefulWidget {
  final NavItem item;
  final String teamId;

  const TeamDetailPage({super.key, required this.item, required this.teamId});

  @override
  State<TeamDetailPage> createState() => _TeamDetailPageState();
}

class _TeamDetailPageState extends State<TeamDetailPage> {
  static final _columns = [
    personColumn((r) => r['user']['name']),
    textColumn(
      'email',
      'Email',
      (r) => r['user']['email'],
      place: ColumnPlace.subtitle,
    ),
    textColumn('mobile', 'Mobile', (r) => maskMobile(r['user']['mobile'])),
    nameColumn(
      'department',
      'Department',
      (r) => r['user']['department']?['name'],
    ),
    nameColumn(
      'designation',
      'Designation',
      (r) => r['user']['designation']?['name'],
    ),
    ListColumn(
      'isActive',
      'Membership status',
      (r) => Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          StatusBadge.active(r['isActive']),
          if (!r['user']['isActive'])
            const StatusBadge('User disabled', tone: Tone.warning, dot: false),
        ],
      ),
    ),
  ];

  late final _path = '$kTeamsResource/${widget.teamId}';
  late final LiveQuery<dynamic> _team;

  @override
  void initState() {
    super.initState();
    _team = LiveQuery(() => api.get('/$_path'), refreshOn: isTeamEvent);
  }

  @override
  void dispose() {
    _team.dispose();
    super.dispose();
  }

  void _openTeams() => context.go(kTeamsPagePath);

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) context.go(kTeamsPagePath, extra: kBackToList);
    },
    child: ListenableBuilder(
      listenable: _team,
      builder: (_, _) {
        if (_team.error case final error?) {
          return AppPage(
            banner: const MastersTabs(),
            children: [
              BackLink(kTeamsTitle, onPressed: _openTeams),
              ErrorState(message: errorText(error), onRetry: _team.reload),
            ],
          );
        }
        if (_team.data case final team?) return _members(team);
        return const AppPage(
          banner: MastersTabs(),
          children: [
            Skeleton(height: 112),
            SizedBox(height: 16),
            Skeleton(height: 256),
          ],
        );
      },
    ),
  );

  Widget _members(MasterRecord team) => ResourceListPage(
    item: widget.item,
    resource: kTeamsResource,
    path: '$_path/members',
    rights: const (
      create: '$kTeamsResource:edit',
      edit: null,
      toggle: '$kTeamsResource:edit',
    ),
    columns: _columns,
    filters: [
      const ListFilter(
        key: 'status',
        label: 'Membership status',
        allLabel: 'All statuses',
        options: kActiveOptions,
      ),
      kDepartmentFilter.of({'stateId': team['state']['id']}),
    ],
    searchHint: 'Search name, email or mobile…',
    addLabel: 'Add members',
    emptyIcon: LucideIcons.users,
    emptyTitle: 'No members yet',
    emptyDescription: "Add people mapped to this team's state.",
    exportable: false,
    nameOf: (member) => member['user']['name'],
    disableText: kMemberDisableText,
    toggleTexts: ToggleTexts(
      enable: 'Enable in team',
      disable: 'Disable in team',
      confirmTitle: (name) => 'Disable $name in this team?',
      done: (name, isActive) =>
          '$name ${isActive ? 'enabled' : 'disabled'} in ${team['name']}.',
    ),
    formBuilder: (_) => AddMembersSheet(team),
    onChanged: _team.refresh,
    headerBuilder: (_, actions) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BackLink(kTeamsTitle, onPressed: _openTeams),
        _TeamCard(team, onChanged: _team.refresh, actions: actions),
        const SizedBox(height: 24),
      ],
    ),
  );
}

class _TeamCard extends StatelessWidget {
  final MasterRecord team;
  final VoidCallback onChanged;
  final List<Widget> actions;

  const _TeamCard(this.team, {required this.onChanged, required this.actions});

  @override
  Widget build(BuildContext context) {
    final type = team['teamType'];
    final lead = team['lead'];
    final List<dynamic> rules = team['rules'];
    final num? lat = team['baseLat'], lon = team['baseLon'];
    final isPinned = lat != null && lon != null;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Semantics(
                header: true,
                child: Text(team['name'], style: kText2xl.semibold),
              ),
              StatusBadge.active(team['isActive']),
              TeamStatusControl(team, onChanged: onChanged),
            ],
          ),
          if (type != null) MutedText(type['fullName'] ?? type['name']),
          Wrap(
            spacing: 24,
            runSpacing: 4,
            children: [
              _Fact('State', team['state']['name']),
              _Fact(
                'Lead',
                lead?['name'] ?? '—',
                note: lead == null ? null : _Note(maskMobile(lead['mobile'])),
              ),
              if (lead?['reportsTo'] case final manager?)
                _Fact('Reporting to', manager),
              _Fact(
                'Base',
                team['baseName'] ?? (isPinned ? 'Pinned on map' : 'Not set'),
                note: isPinned ? _BaseLink(lat, lon) : null,
              ),
              _Fact('Status', teamStatusSince(team)),
              _Fact(
                'Members',
                '${team['activeMembers']} active of ${team['totalMembers']}',
              ),
            ],
          ),
          if (rules.isEmpty)
            const MutedText(
              'Notified automatically when: never (only when picked by hand)',
            )
          else ...[
            const MutedText('Notified automatically when:'),
            RuleList(rules),
          ],
          const SizedBox(),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (context.watch<Session>().can('$kTeamsResource:edit'))
                AppButton(
                  'Edit',
                  icon: LucideIcons.pencil,
                  kind: ButtonKind.outline,
                  onPressed: () =>
                      context.go('$kTeamsPagePath/${team['id']}/edit'),
                ),
              ...actions,
            ],
          ),
        ],
      ),
    );
  }
}

/// "Lead  N. Bora  +91 94••• ••318"
class _Fact extends StatelessWidget {
  final String label;
  final String value;

  /// After the value, or below it when the line is full.
  final Widget? note;

  const _Fact(this.label, this.value, {this.note});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.baseline,
    textBaseline: TextBaseline.alphabetic,
    spacing: 6,
    children: [
      MutedText(label),
      Flexible(
        child: Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(value, style: kTextSm.medium.tabular),
            ?note,
          ],
        ),
      ),
    ],
  );
}

class _Note extends StatelessWidget {
  final String text;
  final TextDecoration? decoration;

  const _Note(this.text, {this.decoration});

  @override
  Widget build(BuildContext context) =>
      MutedText(text, style: kTextSm.tabular.copyWith(decoration: decoration));
}

/// The position of the base; opens it on OpenStreetMap.
class _BaseLink extends StatelessWidget {
  final num lat;
  final num lon;

  const _BaseLink(this.lat, this.lon);

  @override
  Widget build(BuildContext context) => Semantics(
    link: true,
    child: Tooltip(
      message: 'Open the base on OpenStreetMap',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => openLink(
          'https://www.openstreetmap.org/?mlat=$lat&mlon=$lon#map=14/$lat/$lon',
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: kTeamTapHeight),
          child: Align(
            widthFactor: 1, // else it takes a line of its own
            child: _Note(
              '${lat.toStringAsFixed(4)}, ${lon.toStringAsFixed(4)}',
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ),
    ),
  );
}
