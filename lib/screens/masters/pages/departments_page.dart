import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/forms/app_field.dart';
import 'package:sahayak_mobile/components/forms/app_form.dart';
import 'package:sahayak_mobile/components/forms/selects.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/models/option.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/screens/masters/resource_list_page.dart';
import 'package:sahayak_mobile/screens/masters/widgets/list_column.dart';
import 'package:sahayak_mobile/screens/masters/widgets/lookup_builder.dart';
import 'package:sahayak_mobile/screens/masters/widgets/master_form_sheet.dart';
import 'package:sahayak_mobile/screens/masters/widgets/multi_select.dart';
import 'package:sahayak_mobile/screens/masters/widgets/read_only_field.dart';
import 'package:sahayak_mobile/screens/masters/widgets/text_badge.dart';
import 'package:sahayak_mobile/screens/masters/widgets/validators.dart';
import 'package:sahayak_mobile/utils/format.dart';

const _resource = 'departments';
const _disableText =
    'It will stay on existing users and teams but cannot be chosen for new ones.';

class DepartmentsPage extends StatelessWidget {
  final NavItem item;

  const DepartmentsPage({super.key, required this.item});

  static final _columns = [
    numberColumn('code', 'Department ID'),
    textColumn(
      'name',
      'Department Name',
      (r) => r['name'],
      place: ColumnPlace.title,
    ),
    ListColumn(
      'states',
      'States mapped',
      (r) => BadgeList(
        [for (final state in r['states']) state['name']],
        max: kMaxBadges,
        moreSuffix: ' more',
      ),
      sortable: false,
    ),
    ListColumn('nodalOfficer', 'Nodal officer', (r) {
      final officer = r['nodalOfficer'];
      return officer == null
          ? const MutedText(kNoValue)
          : Text(officer['name']);
    }, sortable: false),
    textColumn(
      'phone',
      'Phone',
      (r) => maskMobile(r['nodalOfficer']?['mobile']),
      sortable: false,
    ),
    statusColumn,
  ];

  @override
  Widget build(BuildContext context) => ResourceListPage(
    item: item,
    resource: _resource,
    description: 'Departments, the states they work in and their nodal officers. Department IDs are generated automatically.',
    columns: _columns,
    filters: const [kStatusFilter, kStateFilter],
    searchHint: 'Search name or ID…',
    addLabel: 'Add Department',
    emptyTitle: 'No departments yet',
    emptyDescription: 'Add departments and map them to states.',
    disableText: _disableText,
    formBuilder: DepartmentForm.new,
  );
}

class DepartmentForm extends StatefulWidget {
  final MasterRecord? record;

  const DepartmentForm(this.record, {super.key});

  @override
  State<DepartmentForm> createState() => _DepartmentFormState();
}

class _DepartmentFormState extends State<DepartmentForm> {
  late final _name = TextEditingController(text: widget.record?['name']);
  late List<String> _stateIds = [for (final state in _ownStates) state['id']];
  late String? _officerId = widget.record?['nodalOfficer']?['id'];
  late final _form = AppForm({
    'name': requiredText(_name, 'Department name'),
    'stateIds': () => _stateIds.isEmpty ? 'Select at least one state.' : null,
    'nodalOfficerUserId': () => null,
  }, values: () => [_name.text, _stateIds.join(), _officerId]);

  List<dynamic> get _ownStates => widget.record?['states'] ?? const [];

  @override
  void dispose() {
    _form.dispose();
    _name.dispose();
    super.dispose();
  }

  List<Option> _officerOptions(List<dynamic>? rows) {
    final own = widget.record?['nodalOfficer'];
    return [
      for (final user in rows ?? const [])
        Option(user['id'], user['label'], description: user['email']),
      // Not in the list when disabled, or outside the states of the logged in user
      if (own != null && !(rows ?? const []).any((u) => u['id'] == own['id']))
        Option(
          own['id'],
          own['isActive'] ? own['name'] : '${own['name']} (disabled)',
        ),
    ];
  }

  @override
  Widget build(BuildContext context) => MasterFormSheet(
    resource: _resource,
    noun: 'Department',
    record: widget.record,
    disableText: _disableText,
    form: _form,
    body: () => {
      'name': _name.text,
      'stateIds': _stateIds,
      'nodalOfficerUserId': _officerId,
    },
    children: [
      if (widget.record != null)
        ReadOnlyField(
          label: 'Department ID',
          value: '${widget.record!['code']}',
        ),
      AppTextField(
        form: _form,
        name: 'name',
        label: 'Name',
        controller: _name,
        required: true,
        maxLength: kDepartmentNameLength,
        hint: 'e.g. Revenue Department',
      ),
      AppField(
        form: _form,
        name: 'stateIds',
        label: 'States',
        required: true,
        child: LookupBuilder(
          'states',
          builder: (rows) => MultiSelect(
            options: optionsWithCurrent(rows, _ownStates),
            values: _stateIds,
            enabled: rows != null,
            placeholder: rows == null ? 'Loading states…' : 'Select states',
            searchHint: 'Search states…',
            onChanged: (ids) {
              setState(() => _stateIds = ids);
              _form.picked('stateIds');
            },
          ),
        ),
      ),
      AppField(
        form: _form,
        name: 'nodalOfficerUserId',
        label: 'Nodal officer',
        help: "Someone who works in one of the department's states.",
        child: LookupBuilder(
          'users',
          builder: (rows) => SearchableSelect(
            options: _officerOptions(rows),
            value: _officerId,
            clearable: true,
            enabled: rows != null,
            placeholder: 'No nodal officer',
            searchHint: 'Search users…',
            onChanged: (id) {
              setState(() => _officerId = id);
              _form.picked('nodalOfficerUserId');
            },
          ),
        ),
      ),
    ],
  );
}
