import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/badges.dart';
import 'package:sahayak_mobile/components/forms/app_field.dart';
import 'package:sahayak_mobile/components/forms/app_form.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/screens/masters/resource_list_page.dart';
import 'package:sahayak_mobile/screens/masters/widgets/list_column.dart';
import 'package:sahayak_mobile/screens/masters/widgets/master_form_sheet.dart';
import 'package:sahayak_mobile/screens/masters/widgets/state_district_fields.dart';
import 'package:sahayak_mobile/screens/masters/widgets/validators.dart';

const _resource = 'blocks';
const _disableText =
    'It stays on past records and user mappings but cannot be chosen for new ones.';

class BlocksPage extends StatelessWidget {
  final NavItem item;

  const BlocksPage({super.key, required this.item});

  static final _columns = [
    textColumn('name', 'Block', (r) => r['name'], place: ColumnPlace.title),
    textColumn(
      'district',
      'District',
      (r) => r['district']['name'],
      place: ColumnPlace.subtitle,
    ),
    textColumn('state', 'State', (r) => r['state']['name']),
    numberColumn('lgdCode', 'LGD code'),
    numberColumn('villagesCount', 'Villages'),
    // Reports of a block without a Duty Officer cannot be sent for approval
    ListColumn(
      'approver',
      'Approver',
      (r) => r['hasApprover'] == false
          ? const StatusBadge('No approver', tone: Tone.warning, dot: false)
          : const MutedText('Mapped'),
      sortable: false,
    ),
    statusColumn,
  ];

  @override
  Widget build(BuildContext context) => ResourceListPage(
    item: item,
    resource: _resource,
    description: 'Blocks (LGD sub-districts) of each district. Villages and user mappings hang from them.',
    columns: _columns,
    filters: const [kStatusFilter, kStateFilter, kDistrictFilter],
    searchHint: 'Search name or LGD code…',
    addLabel: 'Add Block',
    emptyTitle: 'No blocks yet',
    emptyDescription:
        'Import the LGD village file under Villages, or add blocks one by one.',
    disableText: _disableText,
    formBuilder: BlockForm.new,
  );
}

class BlockForm extends StatefulWidget {
  final MasterRecord? record;

  const BlockForm(this.record, {super.key});

  @override
  State<BlockForm> createState() => _BlockFormState();
}

class _BlockFormState extends State<BlockForm> {
  late String? _stateId = widget.record?['state']['id'];
  late String? _districtId = widget.record?['district']['id'];
  late final _name = TextEditingController(text: widget.record?['name']);
  late final _lgdCode = TextEditingController(text: widget.record?['lgdCode']);
  late final _form = AppForm({
    'stateId': () => _stateId == null ? 'State is required.' : null,
    'districtId': () => _districtId == null ? 'District is required.' : null,
    'name': requiredText(_name, 'Block name'),
    'lgdCode': lgdCode(_lgdCode),
  }, values: () => [_stateId, _districtId, _name.text, _lgdCode.text]);

  @override
  void dispose() {
    _form.dispose();
    _name.dispose();
    _lgdCode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MasterFormSheet(
    resource: _resource,
    noun: 'Block',
    record: widget.record,
    addDescription: 'A block is an LGD sub-district. Most come from the LGD village import.',
    disableText: _disableText,
    form: _form,
    // Without the state: the server takes it from the district
    body: () => {
      'districtId': _districtId,
      'name': _name.text,
      'lgdCode': _lgdCode.text,
    },
    children: [
      StateDistrictFields(
        form: _form,
        record: widget.record,
        stateId: _stateId,
        districtId: _districtId,
        onChanged: (stateId, districtId) => setState(() {
          _stateId = stateId;
          _districtId = districtId;
        }),
      ),
      AppTextField(
        form: _form,
        name: 'name',
        label: 'Name',
        controller: _name,
        required: true,
        maxLength: kMasterNameLength,
        hint: 'e.g. Demo Block',
        help: 'Unique in the district.',
      ),
      AppTextField(
        form: _form,
        name: 'lgdCode',
        label: 'LGD code',
        controller: _lgdCode,
        maxLength: kLgdCodeLength,
        help: 'Sub-district code from LGD.',
        keyboardType: TextInputType.number,
      ),
    ],
  );
}
