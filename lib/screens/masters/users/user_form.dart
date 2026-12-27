import 'package:flutter/foundation.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/forms/app_field.dart';
import 'package:sahayak_mobile/components/forms/app_form.dart';
import 'package:sahayak_mobile/components/forms/selects.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/models/option.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/screens/masters/users/authenticator_reset.dart';
import 'package:sahayak_mobile/screens/masters/users/password_rules.dart';
import 'package:sahayak_mobile/screens/masters/users/users_constants.dart';
import 'package:sahayak_mobile/screens/masters/users/village_mapping.dart';
import 'package:sahayak_mobile/screens/masters/widgets/bare_field.dart';
import 'package:sahayak_mobile/screens/masters/widgets/fieldset.dart';
import 'package:sahayak_mobile/screens/masters/widgets/lookup_builder.dart';
import 'package:sahayak_mobile/screens/masters/widgets/lookup_field.dart';
import 'package:sahayak_mobile/screens/masters/widgets/master_form_sheet.dart';
import 'package:sahayak_mobile/screens/masters/widgets/multi_select.dart';
import 'package:sahayak_mobile/screens/masters/widgets/read_only_field.dart';
import 'package:sahayak_mobile/screens/masters/widgets/validators.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/lookups.dart';
import 'package:sahayak_mobile/services/session.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/format.dart';

class UserForm extends StatefulWidget {
  final MasterRecord? record;

  const UserForm(this.record, {super.key});

  @override
  State<UserForm> createState() => _UserFormState();
}

class _UserFormState extends State<UserForm> {
  late final _record = widget.record;
  late final _name = TextEditingController(text: _record?['name']);
  late final _email = TextEditingController(text: _record?['email']);
  late final _mobile = TextEditingController(text: _record?['mobile']);
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  late String? _roleId = _record?['role']['id'];
  late String? _departmentId = _record?['department']?['id'];
  late String? _designationId = _record?['designation']?['id'];
  late List<String> _stateIds = [
    for (final state in _record?['states'] ?? const []) state['id'],
  ];
  late String? _districtId = _record?['district']?['id'];
  late String _language = _record?['preferredLanguage'] ?? 'en';
  late String? _managerId = _record?['reportsTo']?['id'];
  bool _passwordOpen = false;

  /// The saved blocks and villages; the rows of the list do not carry them.
  late final Future<void> _mapping = _loadMapping();
  List<dynamic> _savedBlocks = const [];
  List<String> _blockIds = const [];
  List<dynamic> _savedVillages = const [];
  List<dynamic> _villages = const [];
  late bool _isMappingLoaded = _record == null;

  /// The server's name for the password differs between add and edit.
  late final _passwordField = _record == null ? 'password' : 'newPassword';

  late final _form = AppForm(
    {
      'name': requiredText(_name, 'Name'),
      'email': _checkEmail,
      'mobile': () => RegExp(r'^[6-9]\d{9}$').hasMatch(_mobile.text.trim())
          ? null
          : 'Enter a 10-digit mobile number starting with 6, 7, 8 or 9.',
      'roleId': () => _roleId == null ? 'Role is required.' : null,
      'departmentId': () =>
          _departmentId == null ? 'Department is required.' : null,
      'designationId': () =>
          _designationId == null ? 'Designation is required.' : null,
      'stateIds': () => _stateIds.isEmpty ? 'Select at least one state.' : null,
      'districtId': () => null,
      'preferredLanguage': () => null,
      'blockIds': () => null,
      'villageIds': () => null,
      'reportsToUserId': () => null,
      _passwordField: () => _needsPassword
          ? passwordProblem(_password.text, _passwordRules())
          : null,
      'confirmPassword': () => _needsPassword && _confirm.text != _password.text
          ? 'Passwords do not match.'
          : null,
    },
    values: () => [
      for (final text in [_name, _email, _mobile, _password, _confirm])
        text.text,
      _roleId,
      _departmentId,
      _designationId,
      _stateIds.join(),
      _districtId,
      _language,
      _managerId,
      _isMappingChanged,
    ],
  );

  bool get _isMappingChanged {
    Set<dynamic> ids(List<dynamic> rows) => {for (final row in rows) row['id']};
    return !setEquals({..._blockIds}, ids(_savedBlocks)) ||
        !setEquals(ids(_villages), ids(_savedVillages));
  }

  bool get _needsPassword =>
      _record == null || _password.text.isNotEmpty || _confirm.text.isNotEmpty;

  /// The states for the lookups; sorted, so the same states share the cached rows.
  String get _stateKey => ([..._stateIds]..sort()).join(',');

  List<PasswordRule> _passwordRules() => checkPassword(
    _password.text,
    name: _name.text,
    email: _email.text,
    mobile: _mobile.text,
  );

  String? _checkEmail() {
    final email = _email.text.trim();
    if (email.isEmpty) return 'Email is required.';
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(email)
        ? null
        : 'Enter a valid email address.';
  }

  @override
  void dispose() {
    _form.dispose();
    for (final text in [_name, _email, _mobile, _password, _confirm]) {
      text.dispose();
    }
    super.dispose();
  }

  Future<void> _loadMapping() async {
    if (_record == null) return;
    final user = await api.get('/$kUsersResource/${_record['id']}');
    _savedBlocks = user['blocks'] ?? const [];
    _blockIds = [for (final block in _savedBlocks) block['id']];
    _villages = _savedVillages = user['villages'] ?? const [];
    _isMappingLoaded = true;
  }

  /// Sets a picked value and checks its field again.
  void _pick(String field, VoidCallback change) {
    setState(change);
    _form.picked(field);
  }

  Future<void> _pickStates(List<String> ids) async {
    _pick('stateIds', () => _stateIds = ids);
    final key = _stateKey;
    final List<dynamic> departments, districts;
    try {
      [departments, districts] = await Future.wait([
        fetchLookup('departments', query: {'stateIds': key}),
        if (key.isEmpty)
          Future.value(const [])
        else
          fetchLookup('districts', query: {'stateIds': key}),
      ]);
    } on ApiException {
      return; // the server checks both again when saving
    }
    if (!mounted || key != _stateKey) return;
    bool isIn(List<dynamic> rows, String? id) =>
        rows.any((row) => row['id'] == id);

    if (_departmentId != null && !isIn(departments, _departmentId)) {
      setState(() => _departmentId = null);
      _form.changed('departmentId');
    }
    // The user's own district stays while its state does: it may be disabled since
    final own = _record?['district'];
    final keepsOwn =
        own?['id'] == _districtId && _stateIds.contains(own?['stateId']);
    if (_districtId != null && !keepsOwn && !isIn(districts, _districtId)) {
      setState(() => _districtId = null);
      _form.changed('districtId');
    }
  }

  Map<String, dynamic> _body(bool showsMapping) => {
    'name': _name.text,
    'email': _email.text,
    'mobile': _mobile.text,
    'roleId': _roleId,
    'departmentId': _departmentId,
    'designationId': _designationId,
    'stateIds': _stateIds,
    'reportsToUserId': _managerId,
    'districtId': _districtId,
    'preferredLanguage': _language,
    // Left out = unchanged
    if (showsMapping && _isMappingLoaded) ...{
      'blockIds': _blockIds,
      'villageIds': [for (final village in _villages) village['id']],
    },
    if (_password.text.isNotEmpty) _passwordField: _password.text,
  };

  @override
  Widget build(BuildContext context) => LookupBuilder(
    'roles',
    builder: (roles) {
      final roleOptions = lookupOptions(roles ?? const []);
      final role = _record?['role'];
      // Not marked "(disabled)": it may only be a role this user cannot give
      if (role != null && !roleOptions.any((o) => o.value == role['id'])) {
        roleOptions.add(Option(role['id'], role['name']));
      }
      final roleName = roleOptions
          .where((o) => o.value == _roleId)
          .firstOrNull
          ?.label;
      return _sheet(context, roleOptions, kVillageRoles.contains(roleName));
    },
  );

  Widget _sheet(BuildContext context, List<Option> roles, bool showsMapping) {
    final session = context.read<Session>();
    final isSelf = _record != null && _record['id'] == session.user?.id;
    return MasterFormSheet(
      resource: kUsersResource,
      noun: 'User',
      record: _record,
      addDescription: 'New users start enabled and log in with their email.',
      disableText: kUserDisableText,
      statusLockedText: isSelf ? 'You cannot disable your own account.' : null,
      form: _form,
      body: () => _body(showsMapping),
      children: [
        AppTextField(
          form: _form,
          name: 'name',
          label: 'Name',
          controller: _name,
          required: true,
          maxLength: 150,
          hint: 'Full name',
          capitalization: TextCapitalization.words,
        ),
        AppTextField(
          form: _form,
          name: 'email',
          label: 'Email',
          controller: _email,
          required: true,
          hint: 'name@example.com',
          keyboardType: TextInputType.emailAddress,
        ),
        AppTextField(
          form: _form,
          name: 'mobile',
          label: 'Mobile',
          controller: _mobile,
          required: true,
          maxLength: 10,
          hint: '10-digit mobile number',
          keyboardType: TextInputType.phone,
        ),
        AppField(
          form: _form,
          name: 'roleId',
          label: 'Role',
          required: true,
          child: AppSelect(
            options: roles,
            value: _roleId,
            placeholder: 'Select role',
            onChanged: (id) => _pick('roleId', () => _roleId = id),
          ),
        ),
        _department(),
        LookupField(
          form: _form,
          name: 'designationId',
          label: 'Designation',
          lookup: 'designations',
          value: _designationId,
          current: _record?['designation'],
          placeholder: 'Select designation',
          onChanged: (id) => setState(() => _designationId = id),
        ),
        AppField(
          form: _form,
          name: 'stateIds',
          label: 'States',
          required: true,
          child: LookupBuilder(
            'states',
            builder: (rows) => MultiSelect(
              options: optionsWithCurrent(rows, _record?['states'] ?? const []),
              values: _stateIds,
              enabled: rows != null,
              placeholder: 'Select states',
              searchHint: 'Search states…',
              onChanged: _pickStates,
            ),
          ),
        ),
        _district(),
        AppField(
          form: _form,
          name: 'preferredLanguage',
          label: 'Preferred language',
          required: true,
          help: 'For messages and calls.',
          child: AppSelect(
            options: kLanguages,
            value: _language,
            onChanged: (code) =>
                _pick('preferredLanguage', () => _language = code),
          ),
        ),
        if (showsMapping) _villageMapping(),
        _manager(),
        if (_record == null) ..._passwordFields() else _newPassword(),
        if (_record?['authenticatorSince'] != null &&
            _record?['canEdit'] == true &&
            session.can('$kUsersResource:edit'))
          AuthenticatorReset(_record!),
      ],
    );
  }

  Widget _department() => AppField(
    form: _form,
    name: 'departmentId',
    label: 'Department',
    required: true,
    help: _stateIds.isEmpty
        ? null
        : 'Departments that work in all selected states.',
    child: LookupBuilder(
      'departments', // all, to tell a disabled department from one of other states
      builder: (all) => LookupBuilder(
        'departments',
        query: {'stateIds': _stateKey},
        builder: (rows) => AppSelect(
          options: _departmentOptions(rows, all),
          value: _departmentId,
          placeholder: _stateIds.isNotEmpty && (rows?.isEmpty ?? false)
              ? 'No department works in all selected states'
              : 'Select department',
          onChanged: (id) => _pick('departmentId', () => _departmentId = id),
        ),
      ),
    ),
  );

  List<Option> _departmentOptions(List<dynamic>? rows, List<dynamic>? all) {
    final own = _record?['department'];
    final options = lookupOptions(rows ?? const []);
    if (own == null ||
        own['id'] != _departmentId ||
        options.any((o) => o.value == own['id'])) {
      return options;
    }
    final isActive = all?.any((d) => d['id'] == own['id']) ?? false;
    final why = rows == null || all == null
        ? ''
        : isActive
        ? ' (not in all selected states)'
        : ' (disabled)';
    return [...options, Option(own['id'], '${own['name']}$why')];
  }

  Widget _district() => AppField(
    form: _form,
    name: 'districtId',
    label: 'District',
    help: 'Leave empty for the whole state(s).',
    child: LookupBuilder(
      'districts',
      query: {'stateIds': _stateKey},
      enabled: _stateIds.isNotEmpty,
      builder: (rows) {
        final options = lookupOptions(rows ?? const []);
        final own = _record?['district'];
        return SearchableSelect(
          options: [
            ...options,
            if (own != null && !options.any((o) => o.value == own['id']))
              Option(own['id'], own['name']),
          ],
          value: _districtId,
          clearable: true,
          enabled: rows != null,
          placeholder: _stateIds.isEmpty
              ? 'Select states first'
              : 'Whole state(s)',
          searchHint: 'Search districts…',
          onChanged: (id) => _pick('districtId', () => _districtId = id),
        );
      },
    ),
  );

  Widget _villageMapping() => FutureBuilder(
    future: _mapping,
    builder: (_, snapshot) {
      if (!_isMappingLoaded) {
        return MutedText(
          snapshot.hasError
              ? 'Could not load the villages of this user. Close and open the form again.'
              : 'Loading villages…',
        );
      }
      return VillageMapping(
        form: _form,
        stateIds: _stateKey,
        blockIds: _blockIds,
        onBlocksChanged: (ids) => _pick('blockIds', () => _blockIds = ids),
        savedBlocks: _savedBlocks,
        villages: _villages,
        onVillagesChanged: (villages) =>
            _pick('villageIds', () => _villages = villages),
      );
    },
  );

  Widget _manager() => Fieldset(
    title: 'Reporting to',
    children: [
      LookupBuilder(
        'users',
        builder: (rows) {
          final own = _record?['reportsTo'];
          final people = [
            ...?rows?.where((user) => user['id'] != _record?['id']),
            if (own != null &&
                !(rows ?? const []).any((user) => user['id'] == own['id']))
              {
                ...own,
                'label': own['isActive']
                    ? own['name']
                    : '${own['name']} (disabled)',
              },
          ];
          final manager = people
              .where((user) => user['id'] == _managerId)
              .firstOrNull;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              // The title of the frame is its label
              BareField(
                form: _form,
                name: 'reportsToUserId',
                child: Semantics(
                  label: 'Reporting to',
                  child: SearchableSelect(
                    options: [
                      for (final user in people)
                        Option(
                          user['id'],
                          user['label'],
                          description: user['email'],
                        ),
                    ],
                    value: _managerId,
                    clearable: true,
                    enabled: rows != null,
                    placeholder: 'No one (top of the chain)',
                    searchHint: 'Search users…',
                    onChanged: (id) =>
                        _pick('reportsToUserId', () => _managerId = id),
                  ),
                ),
              ),
              ReadOnlyField(
                label: 'Email',
                value: manager?['email'] ?? kNoValue,
              ),
              ReadOnlyField(
                label: 'Mobile',
                value: maskMobile(manager?['mobile']),
              ),
            ],
          );
        },
      ),
    ],
  );

  List<Widget> _passwordFields() {
    final isNew = _record != null;
    return [
      AppTextField(
        form: _form,
        name: _passwordField,
        label: isNew ? 'New password' : 'Password',
        controller: _password,
        required: !isNew,
        isPassword: true,
      ),
      AppTextField(
        form: _form,
        name: 'confirmPassword',
        label: isNew ? 'Confirm new password' : 'Confirm password',
        controller: _confirm,
        required: !isNew,
        isPassword: true,
      ),
      ListenableBuilder(
        // The rules also look at the name, email and mobile
        listenable: _form,
        builder: (_, _) => PasswordChecklist(
          _passwordRules(),
          isEmpty: _password.text.isEmpty,
        ),
      ),
    ];
  }

  Widget _newPassword() => ListenableBuilder(
    listenable: _form,
    builder: (context, _) {
      // An error in a closed section would be invisible
      final isOpen =
          _passwordOpen ||
          _form.errorOf(_passwordField) != null ||
          _form.errorOf('confirmPassword') != null;
      final c = context.colors;
      return Container(
        decoration: BoxDecoration(
          border: Border.all(color: c.border),
          borderRadius: BorderRadius.circular(kRadiusLg),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              button: true,
              expanded: isOpen,
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: () => setState(() => _passwordOpen = !_passwordOpen),
                  borderRadius: BorderRadius.circular(kRadiusLg),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      spacing: 8,
                      children: [
                        Icon(LucideIcons.keyRound, color: c.mutedForeground),
                        Expanded(
                          child: Text(
                            'Set a new password',
                            style: kTextSm.medium,
                          ),
                        ),
                        AnimatedRotation(
                          turns: isOpen ? 0.5 : 0,
                          duration: kFast,
                          child: const Icon(LucideIcons.chevronDown),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (isOpen)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: [
                    const MutedText(
                      'Leave empty to keep the current password. A new password logs this user out everywhere.',
                    ),
                    ..._passwordFields(),
                  ],
                ),
              ),
          ],
        ),
      );
    },
  );
}
