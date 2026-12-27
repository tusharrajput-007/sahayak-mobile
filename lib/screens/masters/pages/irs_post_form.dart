import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/forms/app_field.dart';
import 'package:sahayak_mobile/components/forms/app_form.dart';
import 'package:sahayak_mobile/components/forms/selects.dart';
import 'package:sahayak_mobile/models/option.dart';
import 'package:sahayak_mobile/screens/masters/irs_constants.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/screens/masters/widgets/checkbox_field.dart';
import 'package:sahayak_mobile/screens/masters/widgets/lookup_builder.dart';
import 'package:sahayak_mobile/screens/masters/widgets/lookup_field.dart';
import 'package:sahayak_mobile/screens/masters/widgets/master_form_sheet.dart';
import 'package:sahayak_mobile/screens/masters/widgets/multi_select.dart';

class IrsPostForm extends StatefulWidget {
  final MasterRecord? record;

  /// The state of a new post, from the filter of the list.
  final String? stateId;

  const IrsPostForm(this.record, {super.key, this.stateId});

  @override
  State<IrsPostForm> createState() => _IrsPostFormState();
}

class _IrsPostFormState extends State<IrsPostForm> {
  late String? _stateId = widget.record?['state']['id'] ?? widget.stateId;
  late String _section = widget.record?['section'] ?? kIrsSections.first.value;
  late String _fromLevel = '${widget.record?['fromLevel'] ?? 1}';
  late bool _isCommander = widget.record?['isCommander'] ?? false;
  late String? _holderId = widget.record?['defaultUser']?['id'];
  late String _status =
      widget.record?['defaultStatus'] ?? kIrsPostStatuses.first.value;
  late List<String> _officerIds = [
    for (final officer in widget.record?['officers'] ?? const []) officer['id'],
  ];
  late final _title = TextEditingController(text: widget.record?['title']);
  late final _code = TextEditingController(text: widget.record?['code']);
  late final _sort = TextEditingController(
    text: '${widget.record?['sort'] ?? kIrsDefaultOrder}',
  );
  late final _holderText = TextEditingController(
    text: widget.record?['defaultHolderText'],
  );

  late final _form = AppForm({
    'stateId': () => _stateId == null ? 'Select a state.' : null,
    'section': () => null,
    'sort': () => RegExp(r'^\d{0,3}$').hasMatch(_sort.text)
        ? null
        : 'A number from 0 to 999.',
    'title': () => _title.text.trim().length < 2 ? 'Name the post.' : null,
    'code': _checkCode,
    'fromLevel': () => null,
    'isCommander': () => null,
    'defaultUserId': () => null,
    'defaultHolderText': () =>
        _holderId != null && _holderText.text.trim().isNotEmpty
        ? 'Choose a person or type a name, not both.'
        : null,
    'defaultStatus': () => null,
    'officerIds': () => _officerIds.length > kIrsMaxOfficers
        ? 'At most $kIrsMaxOfficers qualified officers.'
        : null,
  }, values: () => [jsonEncode(_body())]);

  String? _checkCode() {
    final code = _code.text.trim();
    if (code.isEmpty) return 'Give a short code.';
    return RegExp(r'^[A-Za-z0-9-]+$').hasMatch(code)
        ? null
        : 'Letters, digits and "-" only.';
  }

  @override
  void dispose() {
    _form.dispose();
    for (final text in [_title, _code, _sort, _holderText]) {
      text.dispose();
    }
    super.dispose();
  }

  /// People of another state cannot hold the post.
  void _pickState(String id) {
    if (id == _stateId) return;
    setState(() {
      _stateId = id;
      _holderId = null;
      _officerIds = const [];
    });
  }

  /// The people the post already has, while its state is still the same.
  List<dynamic> _own(String field) {
    final record = widget.record;
    if (record == null || record['state']['id'] != _stateId) return const [];
    final own = record[field];
    return own is List ? own : [?own];
  }

  /// The choices with the department of each person.
  List<Option> _people(List<dynamic>? rows, String ownField) {
    final departments = {
      for (final user in rows ?? const []) user['id']: user['department'],
    };
    return [
      for (final option in optionsWithCurrent(rows, _own(ownField)))
        Option(
          option.value,
          option.label,
          description: departments[option.value],
        ),
    ];
  }

  Map<String, dynamic> _body() => {
    'stateId': _stateId,
    'section': _section,
    'title': _title.text.trim(),
    'code': _code.text.trim().toUpperCase(),
    'sort': int.tryParse(_sort.text) ?? 0,
    'isCommander': _isCommander,
    'fromLevel': int.parse(_fromLevel),
    'defaultUserId': _holderId,
    'defaultHolderText': _holderText.text.trim(),
    'defaultStatus': _status,
    'officerIds': _officerIds,
  };

  Widget _select(
    String name,
    String label,
    List<Option> options,
    String value,
    ValueChanged<String> onChanged, {
    bool required = false,
    String? help,
  }) => AppField(
    form: _form,
    name: name,
    label: label,
    required: required,
    help: help,
    child: AppSelect(
      options: options,
      value: value,
      onChanged: (value) {
        setState(() => onChanged(value));
        _form.picked(name);
      },
    ),
  );

  @override
  Widget build(BuildContext context) => MasterFormSheet(
    resource: kIrsResource,
    path: kIrsPath,
    noun: 'IRS post',
    record: widget.record,
    recordName: widget.record?['title'],
    addDescription:
        'Copied into every operation center of the state when it opens.',
    editDescription:
        'Copied into every operation center of the state when it opens.',
    disableText: kIrsDisableText,
    form: _form,
    body: _body,
    children: [
      LookupField(
        form: _form,
        name: 'stateId',
        label: 'State',
        lookup: 'states',
        value: _stateId,
        current: widget.record?['state'],
        placeholder: 'Select state',
        onChanged: _pickState,
      ),
      _select(
        'section',
        'Section',
        kIrsSections,
        _section,
        (value) => _section = value,
        required: true,
      ),
      AppTextField(
        form: _form,
        name: 'sort',
        label: 'Order',
        controller: _sort,
        maxLength: kIrsOrderLength,
        help: 'Lower comes first in its column.',
        keyboardType: TextInputType.number,
      ),
      AppTextField(
        form: _form,
        name: 'title',
        label: 'Post',
        controller: _title,
        required: true,
        maxLength: kIrsTitleLength,
        hint: 'e.g. Safety Officer',
      ),
      AppTextField(
        form: _form,
        name: 'code',
        label: 'Short code',
        controller: _code,
        required: true,
        maxLength: kIrsCodeLength,
        hint: 'e.g. SO',
        capitalization: TextCapitalization.characters,
      ),
      _select(
        'fromLevel',
        'Active from',
        kIrsFromLevels,
        _fromLevel,
        (value) => _fromLevel = value,
        help: 'Below this level the post starts as Standby.',
      ),
      CheckboxField(
        form: _form,
        name: 'isCommander',
        label: 'Incident Commander post',
        help: 'Its holder leads the response and may tick any SOP step. One active per state; the holder needs the irs:approve permission.',
        value: _isCommander,
        onChanged: (value) => setState(() => _isCommander = value),
      ),
      AppField(
        form: _form,
        name: 'defaultUserId',
        label: 'Default holder',
        child: LookupBuilder(
          'users',
          query: {'stateId': _stateId},
          enabled: _stateId != null,
          builder: (rows) => SearchableSelect(
            options: _people(rows, 'defaultUser'),
            value: _holderId,
            clearable: true,
            enabled: rows != null,
            placeholder: _stateId == null ? 'Select a state first' : 'None',
            onChanged: (id) {
              setState(() => _holderId = id);
              _form.picked('defaultUserId');
              // The error "not both" is shown there
              _form.picked('defaultHolderText');
            },
          ),
        ),
      ),
      AppTextField(
        form: _form,
        name: 'defaultHolderText',
        label: 'Or a holder without a login',
        controller: _holderText,
        maxLength: kIrsHolderLength,
        hint: 'e.g. Chief Secretary, Assam',
      ),
      _select(
        'defaultStatus',
        'Default status',
        kIrsPostStatuses,
        _status,
        (value) => _status = value,
      ),
      AppField(
        form: _form,
        name: 'officerIds',
        label: 'Qualified officers',
        help: 'Asked first when the post is vacant ("Fill a vacant post"); the first to accept gets it.',
        child: LookupBuilder(
          'users',
          query: {'stateId': _stateId},
          enabled: _stateId != null,
          builder: (rows) => MultiSelect(
            options: _people(rows, 'officers'),
            values: _officerIds,
            enabled: rows != null,
            maxBadges: kIrsMaxBadges,
            placeholder: _stateId == null
                ? 'Select a state first'
                : 'Choose officers',
            onChanged: (ids) {
              setState(() => _officerIds = ids);
              _form.picked('officerIds');
            },
          ),
        ),
      ),
    ],
  );
}
