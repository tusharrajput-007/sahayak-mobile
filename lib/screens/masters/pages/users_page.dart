import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/utils/format.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/screens/masters/resource_list_page.dart';
import 'package:sahayak_mobile/screens/masters/users/user_form.dart';
import 'package:sahayak_mobile/screens/masters/users/users_constants.dart';
import 'package:sahayak_mobile/screens/masters/widgets/list_column.dart';
import 'package:sahayak_mobile/screens/masters/widgets/list_filter.dart';
import 'package:sahayak_mobile/screens/masters/widgets/lookup_builder.dart';
import 'package:sahayak_mobile/screens/masters/widgets/text_badge.dart';
import 'package:sahayak_mobile/services/session.dart';

class UsersPage extends StatelessWidget {
  final NavItem item;

  const UsersPage({super.key, required this.item});

  static final _columns = [
    personColumn((r) => r['name']),
    textColumn(
      'email',
      'Email',
      (r) => r['email'],
      place: ColumnPlace.subtitle,
    ),
    textColumn('mobile', 'Phone', (r) => maskMobile(r['mobile'])),
    nameColumn('department', 'Department', (r) => r['department']?['name']),
    nameColumn('designation', 'Designation', (r) => r['designation']?['name']),
    textColumn('role', 'Role', (r) => r['role']['name']),
    ListColumn(
      'states',
      'States',
      (r) => BadgeList([
        for (final state in r['states']) state['name'],
      ], max: kMaxUserStates),
      sortable: false,
    ),
    ListColumn('district', 'Jurisdiction', (r) {
      final district = r['district'];
      return district == null
          ? const MutedText('Whole state')
          : Text(district['name']);
    }, sortable: false),
    nameColumn('reportsTo', 'Reporting to', (r) => r['reportsTo']?['name']),
    textColumn(
      'language',
      'Language',
      (r) => labelOf(kLanguages, r['preferredLanguage']),
      sortable: false,
    ),
    statusColumn,
  ];

  static const _filters = [
    kStatusFilter,
    kDepartmentFilter,
    ListFilter(
      key: 'designationId',
      label: 'Designation',
      allLabel: 'All designations',
      lookup: 'designations',
    ),
    ListFilter(
      key: 'roleId',
      label: 'Role',
      allLabel: 'All roles',
      lookup: 'roles',
    ),
    kStateFilter,
    // Also without a state, unlike the other lists
    ListFilter(
      key: 'districtId',
      label: 'District',
      allLabel: 'All districts',
      lookup: 'districts',
      parent: 'stateId',
    ),
  ];

  @override
  Widget build(BuildContext context) => ResourceListPage(
    item: item,
    resource: kUsersResource,
    description: 'People who use SAHAYAK. Each user has one role, works in one or more states (or one district) and has a reporting officer for escalations. Phones are masked on screen; the edit form shows the full number.',
    columns: _columns,
    filters: _filters,
    searchHint: 'Search name, email or mobile…',
    addLabel: 'Add User',
    emptyTitle: 'No users yet',
    emptyDescription: 'Add the people who will use SAHAYAK.',
    disableText: kUserDisableText,
    canEditRow: (user) => user['canEdit'],
    canToggleRow: (user) =>
        user['canEdit'] && user['id'] != context.read<Session>().user?.id,
    formBuilder: UserForm.new,
  );
}
