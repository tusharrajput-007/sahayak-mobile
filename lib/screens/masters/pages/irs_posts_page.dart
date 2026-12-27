import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/badges.dart';
import 'package:sahayak_mobile/components/layout/app_page.dart';
import 'package:sahayak_mobile/components/muted_text.dart';

import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/screens/masters/irs_constants.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/screens/masters/pages/irs_post_form.dart';
import 'package:sahayak_mobile/screens/masters/resource_list_page.dart';
import 'package:sahayak_mobile/screens/masters/widgets/irs_summary.dart';
import 'package:sahayak_mobile/screens/masters/widgets/list_column.dart';
import 'package:sahayak_mobile/screens/masters/widgets/list_filter.dart';
import 'package:sahayak_mobile/screens/masters/widgets/lookup_builder.dart';
import 'package:sahayak_mobile/utils/format.dart';

class IrsPostsPage extends StatefulWidget {
  final NavItem item;

  const IrsPostsPage({super.key, required this.item});

  @override
  State<IrsPostsPage> createState() => _IrsPostsPageState();
}

class _IrsPostsPageState extends State<IrsPostsPage> {
  static const _description =
      'The Incident Response System posts of each state, their default holders and qualified officers. Copied into an operation center when it opens.';

  static final _columns = [
    textColumn(
      'section',
      'Section',
      (r) => labelOf(kIrsSections, r['section']),
      place: ColumnPlace.subtitle,
    ),
    ListColumn(
      'title',
      'Post',
      (r) => Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(r['title']),
          if (r['isCommander'])
            const StatusBadge('Approves the plan', tone: Tone.info, dot: false),
        ],
      ),
      place: ColumnPlace.title,
    ),
    codeColumn('code'),
    textColumn('state', 'State', (r) => r['state']['name']),
    ListColumn('holder', 'Default holder', (r) {
      final String? name = r['defaultUser']?['name'] ?? r['defaultHolderText'];
      return name == null ? const MutedText('Vacant') : Text(name);
    }, sortable: false),
    ListColumn('officers', 'Qualified officers', (r) {
      final List<dynamic> officers = r['officers'];
      return officers.isEmpty
          ? const MutedText(kNoValue)
          : Text(officers.map((o) => o['name']).join(', '));
    }, sortable: false),
    textColumn(
      'fromLevel',
      'From level',
      (r) => r['fromLevel'] > 1 ? 'Level ${r['fromLevel']}' : 'All',
      sortable: false,
    ),
    statusColumn,
  ];

  final _list = GlobalKey<ResourceListPageState>();

  /// Goes up with every change of the posts: the summary then loads again.
  int _version = 0;

  @override
  Widget build(BuildContext context) => ResourceListPage(
    key: _list,
    item: widget.item,
    resource: kIrsResource,
    path: kIrsPath,
    columns: _columns,
    filters: const [
      kStatusFilter,
      kStateFilter,
      ListFilter(
        key: 'section',
        label: 'Section',
        allLabel: 'All sections',
        options: kIrsSections,
      ),
    ],
    searchHint: 'Search post or code…',
    addLabel: 'Add IRS post',
    emptyTitle: 'No IRS posts listed',
    emptyDescription: 'A state without its own list uses the standard IRS list. Choose a state above to customise it.',
    disableText: kIrsDisableText,
    nameOf: (record) => record['title'],
    formBuilder: (record) =>
        IrsPostForm(record, stateId: _list.currentState?.filters['stateId']),
    onChanged: () => setState(() => _version++),
    headerBuilder: (list, actions) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: widget.item.title,
          description: _description,
          actions: actions,
        ),
        if (list.filters['stateId'] case final stateId?)
          IrsSummary(
            key: ValueKey(stateId),
            stateId: stateId,
            version: _version,
            onCustomised: list.refresh,
          )
        else
          const MutedText(
            'Choose a state to see whether it uses the standard list.',
          ),
        const SizedBox(height: 12),
      ],
    ),
  );
}
