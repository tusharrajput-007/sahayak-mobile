import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_dialog.dart';
import 'package:sahayak_mobile/components/layout/app_page.dart';
import 'package:sahayak_mobile/screens/masters/pages/village_import_dialog.dart';
import 'package:sahayak_mobile/services/session.dart';
import 'package:sahayak_mobile/components/forms/app_field.dart';
import 'package:sahayak_mobile/components/forms/app_form.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/screens/masters/resource_list_page.dart';
import 'package:sahayak_mobile/screens/masters/widgets/list_column.dart';
import 'package:sahayak_mobile/screens/masters/widgets/lookup_field.dart';
import 'package:sahayak_mobile/screens/masters/widgets/master_form_sheet.dart';
import 'package:sahayak_mobile/screens/masters/widgets/state_district_fields.dart';
import 'package:sahayak_mobile/screens/masters/widgets/validators.dart';

const _resource = 'villages';
const _disableText =
    'It stays on past reports and user mappings but cannot be chosen for new ones.';

class VillagesPage extends StatelessWidget {
  final NavItem item;

  const VillagesPage({super.key, required this.item});

  static const _description =
      'Villages of each block, with LGD codes. Field Users and Duty Officers are mapped to them.';

  static final _columns = [
    textColumn('name', 'Village', (r) => r['name'], place: ColumnPlace.title),
    textColumn(
      'block',
      'Block',
      (r) => r['block']['name'],
      place: ColumnPlace.subtitle,
    ),
    textColumn('district', 'District', (r) => r['district']['name']),
    numberColumn('lgdCode', 'LGD code'),
    statusColumn,
  ];

  Future<void> _import(BuildContext context, ResourceListPageState list) async {
    final imported = await showAppDialog<bool>(
      context,
      (_) => const VillageImportDialog(),
    );
    if (imported ?? false) list.refresh();
  }

  @override
  Widget build(BuildContext context) => ResourceListPage(
    item: item,
    resource: _resource,
    columns: _columns,
    filters: const [kStatusFilter, kStateFilter, kDistrictFilter, kBlockFilter],
    searchHint: 'Search name or LGD code…',
    addLabel: 'Add Village',
    emptyTitle: 'No villages yet',
    emptyDescription:
        'Import the LGD village file, or add villages one by one.',
    disableText: _disableText,
    formBuilder: VillageForm.new,
    headerBuilder: (list, actions) => PageHeader(
      title: item.title,
      description: _description,
      actions: [
        if (context.read<Session>().can('$_resource:create'))
          AppButton(
            'Import LGD file',
            icon: LucideIcons.upload,
            kind: ButtonKind.outline,
            onPressed: () => _import(context, list),
          ),
        ...actions,
      ],
    ),
  );
}

class VillageForm extends StatefulWidget {
  final MasterRecord? record;

  const VillageForm(this.record, {super.key});

  @override
  State<VillageForm> createState() => _VillageFormState();
}

class _VillageFormState extends State<VillageForm> {
  late String? _stateId = widget.record?['state']['id'];
  late String? _districtId = widget.record?['district']['id'];
  late String? _blockId = widget.record?['block']['id'];
  late final _name = TextEditingController(text: widget.record?['name']);
  late final _lgdCode = TextEditingController(text: widget.record?['lgdCode']);
  late final _form = AppForm(
    {
      'stateId': () => _stateId == null ? 'State is required.' : null,
      'districtId': () => _districtId == null ? 'District is required.' : null,
      'blockId': () => _blockId == null ? 'Block is required.' : null,
      'name': requiredText(_name, 'Village name'),
      'lgdCode': lgdCode(_lgdCode),
    },
    values: () => [_stateId, _districtId, _blockId, _name.text, _lgdCode.text],
  );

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
    noun: 'Village',
    record: widget.record,
    addDescription: 'Most villages come from the LGD village import.',
    disableText: _disableText,
    form: _form,
    // Without state and district: the server takes them from the block
    body: () => {
      'blockId': _blockId,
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
          _blockId = null;
        }),
      ),
      LookupField(
        form: _form,
        name: 'blockId',
        label: 'Block',
        lookup: 'blocks',
        query: {'districtId': _districtId},
        value: _blockId,
        // Of another district only the block list itself counts
        current: widget.record?['district']['id'] == _districtId
            ? (widget.record?['block'])
            : null,
        placeholder: _districtId == null
            ? 'Select a district first'
            : 'Select block',
        enabled: _districtId != null,
        onChanged: (id) => setState(() => _blockId = id),
      ),
      AppTextField(
        form: _form,
        name: 'name',
        label: 'Name',
        controller: _name,
        required: true,
        maxLength: kMasterNameLength,
        hint: 'e.g. Demo Village',
      ),
      AppTextField(
        form: _form,
        name: 'lgdCode',
        label: 'LGD code',
        controller: _lgdCode,
        maxLength: kLgdCodeLength,
        help: 'Village code from LGD.',
        keyboardType: TextInputType.number,
      ),
    ],
  );
}
