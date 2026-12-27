import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/screens/masters/name_master_form.dart';
import 'package:sahayak_mobile/screens/masters/resource_list_page.dart';
import 'package:sahayak_mobile/screens/masters/widgets/list_column.dart';
import 'package:sahayak_mobile/screens/masters/widgets/validators.dart';

const _resource = 'team-types';
const _disableText =
    'Existing teams keep it, but it cannot be chosen for new teams.';

class TeamTypesPage extends StatelessWidget {
  final NavItem item;

  const TeamTypesPage({super.key, required this.item});

  static final _columns = [
    textColumn('name', 'Name', (r) => r['name'], place: ColumnPlace.title),
    textColumn(
      'fullName',
      'Full name',
      (r) => r['fullName'],
      place: ColumnPlace.subtitle,
    ),
    numberColumn('teamsCount', 'Teams'),
    statusColumn,
  ];

  static final _fields = [
    NameMasterField(
      name: 'name',
      label: 'Name',
      required: true,
      maxLength: kTeamTypeNameLength,
      hint: 'e.g. NDRF',
      validator: (text) => requiredText(text, 'Name'),
    ),
    const NameMasterField(
      name: 'fullName',
      label: 'Full name',
      maxLength: kTeamTypeFullNameLength,
      hint: 'e.g. National Disaster Response Force',
    ),
  ];

  @override
  Widget build(BuildContext context) => ResourceListPage(
    item: item,
    resource: _resource,
    description: 'Response forces such as NDRF and SDRF. Response teams are named after them.',
    columns: _columns,
    searchHint: 'Search team types…',
    addLabel: 'Add Team Type',
    emptyTitle: 'No team types yet',
    emptyDescription: 'Add the first team type.',
    disableText: _disableText,
    formBuilder: (record) => NameMasterForm(
      resource: _resource,
      noun: 'Team type',
      record: record,
      disableText: _disableText,
      fields: _fields,
    ),
  );
}
