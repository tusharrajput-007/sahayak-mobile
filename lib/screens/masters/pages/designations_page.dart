import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/screens/masters/name_master_form.dart';
import 'package:sahayak_mobile/screens/masters/resource_list_page.dart';
import 'package:sahayak_mobile/screens/masters/widgets/list_column.dart';
import 'package:sahayak_mobile/screens/masters/widgets/validators.dart';

const _resource = 'designations';
const _disableText =
    'It will stay on existing users but cannot be chosen for new or edited users.';

class DesignationsPage extends StatelessWidget {
  final NavItem item;

  const DesignationsPage({super.key, required this.item});

  static final _columns = [
    textColumn(
      'name',
      'Designation',
      (r) => r['name'],
      place: ColumnPlace.title,
    ),
    numberColumn('usersCount', 'Users'),
    statusColumn,
  ];

  static final _fields = [
    NameMasterField(
      name: 'name',
      label: 'Name',
      required: true,
      maxLength: kMasterNameLength,
      hint: 'e.g. Deputy Secretary',
      validator: (text) => requiredText(text, 'Designation'),
    ),
  ];

  @override
  Widget build(BuildContext context) => ResourceListPage(
    item: item,
    resource: _resource,
    description: 'Job titles for users.',
    columns: _columns,
    searchHint: 'Search designations…',
    addLabel: 'Add Designation',
    emptyTitle: 'No designations yet',
    emptyDescription: 'Add designations before adding users.',
    disableText: _disableText,
    formBuilder: (record) => NameMasterForm(
      resource: _resource,
      noun: 'Designation',
      record: record,
      disableText: _disableText,
      fields: _fields,
    ),
  );
}
