import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/forms/app_field.dart';
import 'package:sahayak_mobile/components/forms/app_form.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/screens/masters/resource_list_page.dart';
import 'package:sahayak_mobile/screens/masters/widgets/list_column.dart';
import 'package:sahayak_mobile/screens/masters/widgets/lookup_field.dart';
import 'package:sahayak_mobile/screens/masters/widgets/master_form_sheet.dart';
import 'package:sahayak_mobile/screens/masters/widgets/validators.dart';

const _resource = 'districts';
const _disableText =
    'It stays on past records but cannot be chosen for new users, team rules or incidents.';

class DistrictsPage extends StatelessWidget {
  final NavItem item;

  const DistrictsPage({super.key, required this.item});

  static final _columns = [
    codeColumn('code'),
    textColumn('name', 'District', (r) => r['name'], place: ColumnPlace.title),
    textColumn(
      'state',
      'State',
      (r) => r['state']['name'],
      place: ColumnPlace.subtitle,
    ),
    numberColumn('lgdCode', 'LGD code', sortable: false),
    textColumn('position', 'Lat, Lon', _position, sortable: false),
    numberColumn('usersCount', 'Users'),
    statusColumn,
  ];

  static String? _position(MasterRecord record) {
    final num? lat = record['lat'], lon = record['lon'];
    if (lat == null) return null;
    return '${lat.toStringAsFixed(4)}, ${lon?.toStringAsFixed(4) ?? '—'}';
  }

  @override
  Widget build(BuildContext context) => ResourceListPage(
    item: item,
    resource: _resource,
    description: 'Districts with their LGD codes and map positions.',
    columns: _columns,
    filters: const [kStatusFilter, kStateFilter],
    searchHint: 'Search name, code or LGD code…',
    addLabel: 'Add District',
    emptyTitle: 'No districts yet',
    emptyDescription: 'Add the districts of a state.',
    disableText: _disableText,
    formBuilder: DistrictForm.new,
  );
}

class DistrictForm extends StatefulWidget {
  final MasterRecord? record;

  const DistrictForm(this.record, {super.key});

  @override
  State<DistrictForm> createState() => _DistrictFormState();
}

class _DistrictFormState extends State<DistrictForm> {
  late String? _stateId = widget.record?['state']['id'];
  late final _name = _text('name');
  late final _code = _text('code');
  late final _lgdCode = _text('lgdCode');
  late final _lat = _text('lat');
  late final _lon = _text('lon');
  late final _form = AppForm(
    {
      'stateId': () => _stateId == null ? 'State is required.' : null,
      'name': requiredText(_name, 'District name'),
      'code': shortCode(_code, 2, 5),
      'lgdCode': lgdCode(_lgdCode),
      'lat': coordinate(_lat, 'Latitude', 90),
      'lon': coordinate(_lon, 'Longitude', 180),
    },
    values: () => [
      _stateId,
      for (final text in [_name, _code, _lgdCode, _lat, _lon]) text.text,
    ],
  );

  TextEditingController _text(String name) =>
      TextEditingController(text: '${widget.record?[name] ?? ''}');

  @override
  void dispose() {
    _form.dispose();
    for (final text in [_name, _code, _lgdCode, _lat, _lon]) {
      text.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MasterFormSheet(
    resource: _resource,
    noun: 'District',
    record: widget.record,
    addDescription:
        'Latitude and longitude place the district on the War Room map.',
    disableText: _disableText,
    form: _form,
    body: () => {
      'stateId': _stateId,
      'name': _name.text,
      'code': _code.text,
      'lgdCode': _lgdCode.text,
      'lat': _lat.text,
      'lon': _lon.text,
    },
    children: [
      LookupField(
        form: _form,
        name: 'stateId',
        label: 'State',
        lookup: 'states',
        value: _stateId,
        current: widget.record?['state'],
        placeholder: 'Select state',
        onChanged: (id) => setState(() => _stateId = id),
      ),
      AppTextField(
        form: _form,
        name: 'name',
        label: 'Name',
        controller: _name,
        required: true,
        maxLength: kMasterNameLength,
        hint: 'e.g. Dhemaji',
      ),
      AppTextField(
        form: _form,
        name: 'code',
        label: 'Code',
        controller: _code,
        required: true,
        maxLength: kDistrictCodeLength,
        hint: 'e.g. DMJ',
        help: '2–5 letters or digits, unique in the state.',
        capitalization: TextCapitalization.characters,
      ),
      AppTextField(
        form: _form,
        name: 'lgdCode',
        label: 'LGD code',
        controller: _lgdCode,
        maxLength: kLgdCodeLength,
        keyboardType: TextInputType.number,
      ),
      AppTextField(
        form: _form,
        name: 'lat',
        label: 'Latitude',
        controller: _lat,
        hint: 'e.g. 27.4833',
        keyboardType: kCoordinateKeyboard,
      ),
      AppTextField(
        form: _form,
        name: 'lon',
        label: 'Longitude',
        controller: _lon,
        hint: 'e.g. 94.5833',
        keyboardType: kCoordinateKeyboard,
      ),
    ],
  );
}
