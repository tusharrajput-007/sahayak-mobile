import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/screens/masters/name_master_form.dart';
import 'package:sahayak_mobile/screens/masters/resource_list_page.dart';
import 'package:sahayak_mobile/screens/masters/widgets/list_column.dart';
import 'package:sahayak_mobile/screens/masters/widgets/validators.dart';

const _resource = 'disaster-types';

class DisasterTypesPage extends StatelessWidget {
  final NavItem item;

  const DisasterTypesPage({super.key, required this.item});

  static final _columns = [
    codeColumn('code'),
    textColumn(
      'name',
      'Type of Disaster',
      (r) => r['name'],
      place: ColumnPlace.title,
    ),
    numberColumn('teamsCount', 'Team rules'),
    numberColumn('meetingsCount', 'Meetings'),
    statusColumn,
  ];

  static final _fields = [
    NameMasterField(
      name: 'name',
      label: 'Name',
      required: true,
      maxLength: kMasterNameLength,
      hint: 'e.g. Flood',
      validator: (text) => requiredText(text, 'Type of disaster'),
    ),
    NameMasterField(
      name: 'code',
      label: 'Code',
      required: true,
      maxLength: kDisasterCodeLength,
      hint: 'e.g. FLD',
      help: '2–5 letters or digits, used in incident codes.',
      capitalization: TextCapitalization.characters,
      validator: (text) => shortCode(text, 2, 5),
    ),
  ];

  @override
  Widget build(BuildContext context) => ResourceListPage(
    item: item,
    resource: _resource,
    description: 'Types of disaster used by team auto-notify rules, incidents and meetings. The code goes into incident codes (AS-FLD-26-01).',
    columns: _columns,
    searchHint: 'Search name or code…',
    addLabel: 'Add Disaster Type',
    emptyTitle: 'No disaster types yet',
    emptyDescription: 'Add the first disaster type.',
    disableText: kDropdownDisableText,
    formBuilder: (record) => NameMasterForm(
      resource: _resource,
      noun: 'Disaster type',
      record: record,
      disableText: kDropdownDisableText,
      fields: _fields,
    ),
  );
}
