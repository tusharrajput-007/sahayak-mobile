import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/screens/masters/name_master_form.dart';
import 'package:sahayak_mobile/screens/masters/resource_list_page.dart';
import 'package:sahayak_mobile/screens/masters/widgets/list_column.dart';
import 'package:sahayak_mobile/screens/masters/widgets/validators.dart';

const _resource = 'states';

class StatesPage extends StatelessWidget {
  final NavItem item;

  const StatesPage({super.key, required this.item});

  static final _columns = [
    codeColumn('shortCode'),
    textColumn('name', 'State/UT', (r) => r['name'], place: ColumnPlace.title),
    numberColumn('lgdCode', 'LGD code', sortable: false),
    numberColumn('districtsCount', 'Districts', sortable: false),
    numberColumn('code', 'State ID'),
    statusColumn,
  ];

  static final _fields = [
    NameMasterField(
      name: 'name',
      label: 'Name',
      required: true,
      maxLength: kMasterNameLength,
      hint: 'e.g. Gujarat',
      validator: (text) => requiredText(text, 'State name'),
    ),
    NameMasterField(
      name: 'shortCode',
      label: 'Code',
      required: true,
      maxLength: kStateCodeLength,
      hint: 'e.g. GJ',
      help: '2–3 letters, used in incident codes.',
      capitalization: TextCapitalization.characters,
      validator: (text) => shortCode(text, 2, 3),
    ),
    const NameMasterField(
      name: 'lgdCode',
      label: 'LGD code',
      maxLength: kLgdCodeLength,
      hint: 'e.g. 24',
      help: 'Local Government Directory code, so other systems can match this state.',
      keyboardType: TextInputType.number,
      validator: lgdCode,
    ),
  ];

  @override
  Widget build(BuildContext context) => ResourceListPage(
    item: item,
    resource: _resource,
    description: 'States and union territories. The code (e.g. AS) goes into incident codes; State IDs are generated automatically.',
    columns: _columns,
    searchHint: 'Search name, code or ID…',
    addLabel: 'Add State',
    emptyTitle: 'No states yet',
    emptyDescription: 'Add the first state.',
    disableText: kDropdownDisableText,
    formBuilder: (record) => NameMasterForm(
      resource: _resource,
      noun: 'State',
      record: record,
      disableText: kDropdownDisableText,
      idLabel: 'State ID',
      fields: _fields,
    ),
  );
}
