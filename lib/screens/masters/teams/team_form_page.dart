import 'dart:convert';

import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/forms/app_field.dart';
import 'package:sahayak_mobile/components/forms/app_form.dart';
import 'package:sahayak_mobile/components/forms/selects.dart';
import 'package:sahayak_mobile/components/forms/user_picker.dart';
import 'package:sahayak_mobile/components/layout/app_page.dart';
import 'package:sahayak_mobile/components/layout/masters_tabs.dart';
import 'package:sahayak_mobile/components/skeleton.dart';
import 'package:sahayak_mobile/components/states.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/models/option.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/screens/masters/teams/member_panels.dart';
import 'package:sahayak_mobile/screens/masters/teams/rule_editor.dart';
import 'package:sahayak_mobile/screens/masters/teams/teams_constants.dart';
import 'package:sahayak_mobile/screens/masters/widgets/form_page.dart';
import 'package:sahayak_mobile/screens/masters/widgets/location_picker.dart';
import 'package:sahayak_mobile/screens/masters/widgets/lookup_builder.dart';
import 'package:sahayak_mobile/screens/masters/widgets/lookup_field.dart';
import 'package:sahayak_mobile/screens/masters/widgets/validators.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/lookups.dart';
import 'package:sahayak_mobile/screens/masters/widgets/section_title.dart';
import 'package:sahayak_mobile/services/retry.dart';

/// Adds a team, or loads and edits the one with [teamId].
class TeamFormPage extends StatefulWidget {
  final String? teamId;

  const TeamFormPage({super.key, this.teamId});

  @override
  State<TeamFormPage> createState() => _TeamFormPageState();
}

class _TeamFormPageState extends State<TeamFormPage> {
  late Future<dynamic> _team = _load();

  Future<dynamic> _load() => api.get('/$kTeamsResource/${widget.teamId}');

  @override
  Widget build(BuildContext context) {
    if (widget.teamId == null) return const _TeamForm(null);
    return FutureBuilder(
      future: _team,
      builder: (_, snapshot) {
        if (snapshot.connectionState != ConnectionState.waiting) {
          if (snapshot.data case final team?) return _TeamForm(team);
          return AppPage(
            banner: const MastersTabs(),
            children: [
              ErrorState(
                message: errorText(snapshot.error!),
                onRetry: () => setState(() => _team = _load()),
              ),
            ],
          );
        }
        return const AppPage(
          banner: MastersTabs(),
          children: [
            Skeleton(height: 32, width: 192),
            SizedBox(height: 16),
            Skeleton(height: 384),
          ],
        );
      },
    );
  }
}

class _TeamForm extends StatefulWidget {
  final MasterRecord? record;

  const _TeamForm(this.record);

  @override
  State<_TeamForm> createState() => _TeamFormState();
}

class _TeamFormState extends State<_TeamForm> {
  late final _record = widget.record;
  late final _name = _text('name');
  late final _lat = _text('baseLat');
  late final _lon = _text('baseLon');
  late final _baseName = _text('baseName');
  late String? _stateId = _record?['state']['id'];
  late String _typeId = _record?['teamType']?['id'] ?? '';
  late String _agency = _record?['agency'] ?? '';
  late List<PickerUser> _members = [
    for (final member in _record?['members'] ?? const [])
      PickerUser.fromJson({
        ...member,
        'designation': member['designation']?['name'],
        'department': member['department']?['name'],
      }),
  ];
  late String? _leadId = _record?['lead']?['id'];
  late List<TeamRule> _rules = [
    for (final rule in _record?['rules'] ?? const []) TeamRule.fromJson(rule),
  ];

  /// The districts of the state, for the map and the rules; null while they load.
  List<dynamic>? _districts;
  bool _saving = false;

  late final _form = AppForm({
    'name': requiredText(_name, 'Team name'),
    'stateId': () => _stateId == null ? 'State is required.' : null,
    'teamTypeId': () => null,
    'agency': () => null,
    'memberIds': () =>
        _members.isEmpty ? 'Add at least one team member.' : null,
    'leadUserId': () => _leadId == null ? 'Lead is required.' : null,
    'baseLat': () => checkBase(_lat.text, _lon.text, 'Latitude', 90),
    'baseLon': () => checkBase(_lon.text, _lat.text, 'Longitude', 180),
    'baseName': () => null,
    'rules': () => null,
  }, values: () => [jsonEncode(_body())]);

  TextEditingController _text(String name) =>
      TextEditingController(text: '${_record?[name] ?? ''}');

  @override
  void initState() {
    super.initState();
    _loadDistricts();
  }

  @override
  void dispose() {
    _form.dispose();
    for (final text in [_name, _lat, _lon, _baseName]) {
      text.dispose();
    }
    super.dispose();
  }

  Future<void> _loadDistricts() async {
    final stateId = _stateId;
    if (stateId == null) return;
    try {
      final rows = await withRetries(
        () => fetchLookup('districts', query: {'stateId': stateId}),
      );
      if (!mounted || stateId != _stateId) return;
      setState(() => _districts = rows);
      _dropOtherDistricts();
    } on ApiException catch (e) {
      showErrorToast(e);
      // A failed list is empty, not loading for ever
      if (mounted && stateId == _stateId) {
        setState(() => _districts = const []);
      }
    }
  }

  /// Districts of another state cannot be in a rule.
  void _dropOtherDistricts() {
    final known = {for (final option in _districtOptions()) option.value};
    if (_rules.every((rule) => known.containsAll(rule.districtIds))) return;
    setState(() {
      _rules = [
        for (final rule in _rules)
          rule.copyWith(
            districtIds: [...rule.districtIds.where(known.contains)],
          ),
      ];
    });
    _form.changed('rules');
  }

  List<Option> _districtOptions() => optionsWithCurrent(_districts, [
    if (_record?['state']['id'] == _stateId)
      ...{
        for (final rule in _record?['rules'] ?? const [])
          for (final district in rule['districts']) district['id']: district,
      }.values,
  ]);

  /// Sets a picked value and checks its field again.
  void _pick(String field, VoidCallback change) {
    setState(change);
    _form.picked(field);
  }

  void _pickState(String id) {
    if (id == _stateId) return;
    setState(() {
      _stateId = id;
      _districts = null;
    });
    _loadDistricts();
  }

  void _setMembers(List<PickerUser> members) => _pick('memberIds', () {
    _members = members;
    // The lead is one of the members
    if (!members.any((member) => member.id == _leadId)) _leadId = null;
  });

  LatLng? _base() {
    final lat = double.tryParse(_lat.text.trim());
    final lon = double.tryParse(_lon.text.trim());
    // Written this way round it also refuses "NaN"
    return lat != null && lon != null && lat.abs() <= 90 && lon.abs() <= 180
        ? LatLng(lat, lon)
        : null;
  }

  void _setBase(LatLng? point) {
    setState(() {
      _lat.text = '${point?.latitude ?? ''}';
      _lon.text = '${point?.longitude ?? ''}';
    });
    _form.changed('baseLat');
    _form.changed('baseLon');
  }

  Map<String, dynamic> _body() => {
    'name': _name.text,
    'stateId': _stateId,
    'teamTypeId': _typeId.isEmpty ? null : _typeId,
    'agency': _agency.isEmpty ? null : _agency,
    'leadUserId': _leadId,
    'memberIds': [for (final member in _members) member.id],
    'rules': [for (final rule in _rules) rule.toJson()],
    'baseLat': _lat.text.trim(),
    'baseLon': _lon.text.trim(),
    'baseName': _baseName.text,
  };

  Future<void> _save() async {
    if (!_form.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      final team = _record == null
          ? await api.post('/$kTeamsResource', _body())
          : await api.patch('/$kTeamsResource/${_record['id']}', _body());
      clearLookups();
      showToast('Team ${_record == null ? 'added' : 'updated'}.');
      if (mounted) context.go('$kTeamsPagePath/${team['id']}');
    } catch (e) {
      if (mounted) _form.showError(e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => FormPage(
    title: _record == null ? 'Add team' : 'Edit team',
    description: _record == null
        ? 'Name the team, pick its state and members, then say when it is called.'
        : 'Change ${_record['name']}, its members and when it is called.',
    backLabel: _record?['name'] ?? kTeamsTitle,
    onLeave: ({required isBack}) => _record == null
        ? context.go(kTeamsPagePath, extra: isBack ? kBackToList : null)
        : context.go('$kTeamsPagePath/${_record['id']}'),
    form: _form,
    saving: _saving,
    onSave: _save,
    children: [
      AppTextField(
        form: _form,
        name: 'name',
        label: 'Team name',
        controller: _name,
        required: true,
        maxLength: kTeamNameLength,
        hint: 'e.g. Assam Flood Core',
      ),
      LookupField(
        form: _form,
        name: 'stateId',
        label: 'State',
        lookup: 'states',
        value: _stateId,
        current: _record?['state'],
        placeholder: 'Select state',
        onChanged: _pickState,
      ),
      AppField(
        form: _form,
        name: 'teamTypeId',
        label: 'Team type',
        help:
            'e.g. Water rescue or Medical (Help requests match teams by type).',
        child: LookupBuilder(
          'team-types',
          builder: (rows) => AppSelect(
            options: [
              const Option('', 'None'),
              ...optionsWithCurrent(rows, [?_record?['teamType']]),
            ],
            value: _typeId,
            onChanged: (id) => _pick('teamTypeId', () => _typeId = id),
          ),
        ),
      ),
      AppField(
        form: _form,
        name: 'agency',
        label: 'Agency',
        help: 'NDRF, SDRF, … (SitReps split the people rescued by agency).',
        child: AppSelect(
          options: const [Option('', 'Not set'), ...kTeamAgencies],
          value: _agency,
          onChanged: (agency) => _pick('agency', () => _agency = agency),
        ),
      ),
      AppField(
        form: _form,
        name: 'memberIds',
        label: 'Members',
        required: true,
        child: MemberPanels(
          stateId: _stateId,
          members: _members,
          onChanged: _setMembers,
        ),
      ),
      AppField(
        form: _form,
        name: 'leadUserId',
        label: 'Lead',
        required: true,
        help: 'One of the members.',
        child: AppSelect(
          options: [
            for (final member in _members)
              Option(member.id, member.name, description: member.role),
          ],
          value: _leadId,
          enabled: _members.isNotEmpty,
          placeholder: _members.isEmpty
              ? 'Add members first'
              : 'Select the lead',
          onChanged: (id) => _pick('leadUserId', () => _leadId = id),
        ),
      ),
      ..._baseFields(),
      AppField(
        form: _form,
        name: 'rules',
        label: null,
        child: RuleEditor(
          rules: _rules,
          onChanged: (rules) => _pick('rules', () => _rules = rules),
          savedDisasters: [
            for (final rule in _record?['rules'] ?? const [])
              ?rule['disasterType'],
          ],
          districts: _districtOptions(),
          hasState: _stateId != null,
          isLoadingDistricts: _districts == null,
        ),
      ),
    ],
  );

  List<Widget> _baseFields() => [
    const SectionTitle(
      'Base',
      'Where the team waits. Help requests measure the distance to the nearest team from here.',
    ),
    ListenableBuilder(
      listenable: Listenable.merge([
        _lat,
        _lon,
      ]), // a typed position moves the pin
      builder: (_, _) => LocationPicker(
        value: _base(),
        onChanged: _setBase,
        places: _districts ?? const [],
        placesLabel: 'Go to district HQ',
        onPlace: (district) {
          if (_baseName.text.isNotEmpty) return;
          _baseName.text = '$district district HQ';
          _form.changed('baseName');
        },
        label: 'Team base map: click to place the pin, drag the pin to move it',
      ),
    ),
    AppTextField(
      form: _form,
      name: 'baseLat',
      label: 'Latitude',
      controller: _lat,
      hint: 'e.g. 26.144500',
      keyboardType: kCoordinateKeyboard,
    ),
    AppTextField(
      form: _form,
      name: 'baseLon',
      label: 'Longitude',
      controller: _lon,
      hint: 'e.g. 91.736200',
      keyboardType: kCoordinateKeyboard,
    ),
    AppTextField(
      form: _form,
      name: 'baseName',
      label: 'Base name or address',
      controller: _baseName,
      maxLength: kBaseNameLength,
      hint: 'e.g. SDRF post, Dhemaji',
    ),
  ];
}
