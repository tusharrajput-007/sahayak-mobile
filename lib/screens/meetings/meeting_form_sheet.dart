import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/app_sheet.dart';
import 'package:sahayak_mobile/components/forms/app_field.dart';
import 'package:sahayak_mobile/components/forms/app_form.dart';
import 'package:sahayak_mobile/components/forms/date_time_pickers.dart';
import 'package:sahayak_mobile/components/forms/selects.dart';
import 'package:sahayak_mobile/components/forms/toggles.dart';
import 'package:sahayak_mobile/components/forms/user_picker.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/components/skeleton.dart';
import 'package:sahayak_mobile/components/states.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/models/incident.dart';
import 'package:sahayak_mobile/models/meeting.dart';
import 'package:sahayak_mobile/models/option.dart';
import 'package:sahayak_mobile/models/ref.dart';
import 'package:sahayak_mobile/screens/meetings/guests_field.dart';
import 'package:sahayak_mobile/screens/meetings/meeting_draft.dart';
import 'package:sahayak_mobile/screens/meetings/meeting_messages.dart';
import 'package:sahayak_mobile/screens/meetings/meetings_constants.dart';
import 'package:sahayak_mobile/screens/meetings/members_field.dart';
import 'package:sahayak_mobile/screens/meetings/video_field.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/console.dart';
import 'package:sahayak_mobile/services/live_query.dart';
import 'package:sahayak_mobile/services/lookups.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// Opens the meeting form and returns the id of the saved meeting, or null.
/// With [meetingId] it edits that meeting; [incident] and [startNow] prefill a new one.
Future<String?> openMeetingForm(
  BuildContext context, {
  String? meetingId,
  Incident? incident,
  bool startNow = false,
}) => showAppSheet(
  context,
  (_) => meetingId == null
      ? _MeetingForm(
          MeetingDraft.create(incident: incident, startNow: startNow),
        )
      : _MeetingLoader(meetingId),
  wideWidth: kMeetingSheetWidth,
);

/// Fetches the meeting to edit, then shows the form.
class _MeetingLoader extends StatefulWidget {
  final String meetingId;

  const _MeetingLoader(this.meetingId);

  @override
  State<_MeetingLoader> createState() => _MeetingLoaderState();
}

class _MeetingLoaderState extends State<_MeetingLoader> {
  late final _query = LiveQuery(
    () async => MeetingDraft.edit(
      MeetingDetail.fromJson(await api.get('/meetings/${widget.meetingId}')),
    ),
  );

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _query,
    builder: (context, _) {
      final draft = _query.data;
      if (draft != null) return _MeetingForm(draft);
      final error = _query.error;
      return AppSheet(
        title: 'Edit meeting',
        children: [
          if (error != null)
            ErrorState(message: errorText(error), onRetry: _query.reload)
          else
            for (var i = 0; i < 6; i++) const Skeleton(height: 60),
        ],
      );
    },
  );
}

class _MeetingForm extends StatefulWidget {
  final MeetingDraft draft;

  const _MeetingForm(this.draft);

  @override
  State<_MeetingForm> createState() => _MeetingFormState();
}

class _MeetingFormState extends State<_MeetingForm> {
  late final _draft = widget.draft;
  late final _record = _draft.record;
  late final TextEditingController _title = TextEditingController(
    text: _draft.title,
  )..addListener(() => _draft.title = _title.text);
  late final TextEditingController _link = TextEditingController(
    text: _draft.videoLink,
  )..addListener(() => _draft.videoLink = _link.text);

  // The server's field names, in the order of the screen
  late final _form = AppForm({
    'startAt': () => null,
    'endAt': _draft.endError,
    'title': _draft.titleError,
    'incidentId': () => null,
    'stateId': () => _draft.stateId == null ? 'State is required.' : null,
    'disasterTypeId': () =>
        _draft.disasterTypeId == null ? 'Type of disaster is required.' : null,
    'teamId': () => null,
    'memberIds': _draft.membersError,
    'guests': () => null,
    'editorUserId': () => null,
    'videoProvider': _draft.providerError,
    'videoLink': () => _draft.linkError(
      isAutomatic: _accounts.isAutomatic(_draft.videoProvider),
    ),
  }, values: () => _draft.values);

  bool _allStates = false;
  bool _saving = false;

  /// Names of people chosen outside the shown list, by id.
  late final _names = {
    for (final member in _record?.members ?? const <Ref>[])
      member.id: member.name,
  };

  late final _states = LiveQuery(() => fetchLookup('states'));
  late final _disasterTypes = LiveQuery(() => fetchLookup('disaster-types'));
  late final _integrations = LiveQuery(
    () async => VideoAccounts(await api.get('/meta/integrations')),
  );
  late final _teams = _ofState(
    (query) => fetchLookup('response-teams', query: query),
  );
  late final _editors = _ofState(
    (query) async => await api.get('/meetings/editors', query: query),
  );
  late final _users = LiveQuery<List<PickerUser>>(() async {
    if (!_allStates && _draft.stateId == null) return [];
    final query = {'stateId': _allStates ? null : _draft.stateId};
    final rows = await fetchLookup('users', query: query);
    return [for (final row in rows) PickerUser.fromJson(row)];
  });
  late final _queries = <LiveQuery<Object>>[
    _states,
    _disasterTypes,
    _integrations,
    _teams,
    _editors,
    _users,
  ];

  /// Rows of the chosen state; none without a state.
  LiveQuery<List<dynamic>> _ofState(
    Future<List<dynamic>> Function(Map<String, dynamic> query) load,
  ) => LiveQuery(
    () async => _draft.stateId == null ? [] : load({'stateId': _draft.stateId}),
  );

  VideoAccounts get _accounts => _integrations.data ?? const VideoAccounts();

  @override
  void dispose() {
    for (final query in _queries) {
      query.dispose();
    }
    _title.dispose();
    _link.dispose();
    _form.dispose();
    super.dispose();
  }

  /// Applies a change of field [name] and checks it.
  void _pick(String name, VoidCallback change) {
    setState(change);
    _form.picked(name);
  }

  void _moveStart({String? date, String? time}) {
    _pick('startAt', () => _draft.moveStart(date: date, time: time));
    _form.changed('endAt');
  }

  void _chooseIncident(String? id) {
    final oldState = _draft.stateId;
    _pick(
      'incidentId',
      () => _draft.chooseIncident(id, context.read<Console>().incidents),
    );
    _form
      ..changed('stateId')
      ..changed('disasterTypeId');
    if (_draft.stateId != oldState) _reloadOfState();
  }

  void _chooseState(String id) {
    if (id == _draft.stateId) return;
    _pick('stateId', () => _draft.stateId = id);
    _reloadOfState();
  }

  void _reloadOfState() {
    _teams.reload();
    _editors.reload();
    if (!_allStates) _users.reload();
  }

  void _setAllStates(bool value) {
    setState(() => _allStates = value);
    _users.reload();
  }

  Future<void> _chooseTeam(String? id) async {
    _pick('teamId', () => _draft.teamId = id);
    if (id == null) return;
    final dynamic team;
    try {
      team = await api.get('/response-teams/$id');
    } catch (e) {
      return showErrorToast(e);
    }
    // Another team was chosen meanwhile
    if (!mounted || _draft.teamId != id) return;

    final members = team['members'] as List;
    final types = {
      for (final rule in team['rules']) ?rule['disasterType']?['id'] as String?,
    };
    _pick('memberIds', () {
      for (final member in members) {
        _names[member['id']] = member['name'];
        _draft.memberIds.add(member['id']);
      }
      if (types.length == 1) _draft.disasterTypeId ??= types.single;
    });
    _form.changed('disasterTypeId');
    showToast(
      '${members.length} member${members.length == 1 ? '' : 's'} '
      'of ${team['name']} selected.',
      kind: ToastKind.info,
    );
  }

  void _toggleMember(PickerUser user) => _pick('memberIds', () {
    _names[user.id] = user.name;
    if (!_draft.memberIds.remove(user.id)) _draft.memberIds.add(user.id);
  });

  void _setGuests(List<Guest> guests) {
    _pick('guests', () => _draft.guests = guests);
    _form.changed('memberIds'); // a guest is enough
  }

  /// With an automatic provider on, a new choice drops the shown link: SAHAYAK makes a new one,
  /// or keeps its own when the saved provider is chosen again.
  void _chooseProvider(String? provider) {
    // Together, because each of the two is checked against the other
    _pick('videoProvider', () {
      _draft.videoProvider = provider;
      if (!_accounts.hasAutomatic) return;
      final keepsOwn =
          provider == _record?.videoProvider && _accounts.ownsLinkOf(_record);
      _link.text = keepsOwn ? _record!.videoLink! : '';
    });
    _form.changed('videoLink');
  }

  Future<void> _save() async {
    if (!_form.validate()) return;
    setState(() => _saving = true);
    final id = _record?.id;
    final body = _draft.toJson(
      whatsappEnabled: context.read<Console>().frame?.whatsappEnabled ?? false,
    );
    try {
      final saved = id == null
          ? await api.post('/meetings', body)
          : await api.patch('/meetings/$id', body);
      _showResult(saved);
      if (mounted) Navigator.pop(context, saved['id'] as String);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _form.showError(e);
    }
  }

  void _showResult(Map<String, dynamic> saved) {
    final warning = videoWarning(saved, isNew: _record == null);
    if (warning != null) {
      showToast(
        warning,
        kind: ToastKind.warning,
        duration: kVideoWarningDuration,
      );
    } else {
      final done = _record != null
          ? 'Meeting updated.'
          : _draft.startNow
          ? 'Meeting started.'
          : 'Meeting scheduled.';
      showToast('$done ${notifiedText(saved['notified'])}');
    }
    final leftover = leftoverWarning(saved);
    if (leftover != null) {
      showToast(
        leftover,
        kind: ToastKind.warning,
        duration: kLeftoverWarningDuration,
      );
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge(_queries),
    builder: (context, _) => FormSheet(
      title: _record == null ? 'New meeting' : 'Edit meeting',
      description: _record == null
          ? 'Members are told in SAHAYAK Notifications; Email and SMS as '
                'chosen below.'
          : 'Change "${_record.title}". People still invited are told about '
                'changes to the title, time or link.',
      form: _form,
      saving: _saving,
      saveLabel: _record != null
          ? 'Save'
          : _draft.startNow
          ? 'Start now and notify everyone'
          : 'Schedule for later',
      onSave: _save,
      children: [
        if (_record == null)
          SwitchRow(
            label: 'Start now',
            description:
                'The meeting starts at once and everyone is called. '
                'Off: schedule it for later.',
            value: _draft.startNow,
            onChanged: (value) => _pick('endAt', () => _draft.startNow = value),
          ),
        if (!_draft.startNow) _times(),
        AppTextField(
          form: _form,
          name: 'title',
          label: 'Title / Agenda',
          required: true,
          controller: _title,
          maxLength: kMeetingTitleLength,
          hint: 'e.g. Cyclone preparedness review',
          capitalization: TextCapitalization.sentences,
        ),
        _incidentField(),
        _placeFields(),
        _teamField(),
        _membersField(),
        AppField(
          form: _form,
          name: 'guests',
          label: 'Guests',
          child: GuestsField(guests: _draft.guests, onChanged: _setGuests),
        ),
        _editorField(),
        _notifyFields(),
        VideoField(
          form: _form,
          draft: _draft,
          accounts: _accounts,
          link: _link,
          onProvider: _chooseProvider,
        ),
      ],
    ),
  );

  Widget _times() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 16,
    children: [
      _Pair(
        AppField(
          form: _form,
          name: 'startDate',
          label: 'Start date',
          required: true,
          child: DateInput(
            value: _draft.startDate,
            onChanged: (day) => _moveStart(date: day),
          ),
        ),
        AppField(
          form: _form,
          name: 'startAt',
          label: 'Start time',
          required: true,
          child: TimeInput(
            value: _draft.startTime,
            onChanged: (time) => _moveStart(time: time),
          ),
        ),
      ),
      _Pair(
        AppField(
          form: _form,
          name: 'endAt',
          label: 'End time',
          required: true,
          child: TimeInput(
            value: _draft.endTime,
            start: _draft.startTime,
            dayOffset: _draft.endDayOffset,
            onChanged: (time) => _pick('endAt', () => _draft.endTime = time),
          ),
        ),
        AppField(
          form: _form,
          name: 'endDate',
          label: 'End date',
          required: true,
          child: DateInput(
            value: _draft.endDate,
            min: _draft.startDate,
            onChanged: (day) => _pick('endAt', () => _draft.endDate = day),
          ),
        ),
      ),
      const MutedText('Times are Indian Standard Time (IST).', style: kTextXs),
    ],
  );

  Widget _incidentField() {
    final saved = _record?.incident;
    final options = [
      for (final i in context.watch<Console>().incidents)
        Option(i.id, '${i.code} · ${i.name}', description: i.stateName),
    ];
    if (saved != null && !options.any((o) => o.value == saved.id)) {
      options.add(Option(saved.id, saved.name));
    }
    return AppField(
      form: _form,
      name: 'incidentId',
      label: 'Operation center',
      help:
          'Its minutes and transcript are kept with the incident; action items '
          'can become its tasks.',
      child: SearchableSelect(
        options: options,
        value: _draft.incidentId,
        onChanged: _chooseIncident,
        clearable: true,
        placeholder: options.isEmpty
            ? 'No open operation center'
            : 'None (a meeting outside an incident)',
        searchHint: 'Search incidents…',
      ),
    );
  }

  Widget _placeFields() => Column(
    spacing: 16,
    children: [
      AppField(
        form: _form,
        name: 'stateId',
        label: 'State',
        required: true,
        child: AppSelect(
          options: _withSaved(_states.data, _record?.state),
          value: _draft.stateId,
          onChanged: _chooseState,
          placeholder: 'Select state',
        ),
      ),
      AppField(
        form: _form,
        name: 'disasterTypeId',
        label: 'Type of Disaster',
        required: true,
        child: AppSelect(
          options: _withSaved(_disasterTypes.data, _record?.disasterType),
          value: _draft.disasterTypeId,
          onChanged: (id) =>
              _pick('disasterTypeId', () => _draft.disasterTypeId = id),
          placeholder: 'Select type of disaster',
        ),
      ),
    ],
  );

  /// The active rows, and the saved value even when it was disabled meanwhile.
  List<Option> _withSaved(List<dynamic>? rows, Ref? saved) => [
    ...lookupOptions(rows ?? []),
    if (saved != null && !(rows ?? []).any((row) => row['id'] == saved.id))
      // Until the rows are here nobody knows whether it is disabled
      Option(saved.id, rows == null ? saved.name : '${saved.name} (disabled)'),
  ];

  /// Teams whose rules name the chosen type of disaster come first.
  List<Option> _teamOptions() {
    bool fits(dynamic team) =>
        (team['disasterTypeIds'] as List).contains(_draft.disasterTypeId);
    final teams = _teams.data ?? [];
    final saved = _record?.team;
    return [
      for (final team in teams.where(fits))
        Option(
          team['id'],
          team['label'],
          description: 'Notified for this type of disaster',
        ),
      for (final team in teams)
        if (!fits(team)) Option(team['id'], team['label']),
      if (saved != null &&
          saved.id == _draft.teamId &&
          !teams.any((team) => team['id'] == saved.id))
        Option(
          saved.id,
          _teams.data == null ? saved.name : '${saved.name} (disabled)',
        ),
    ];
  }

  Widget _teamField() {
    final options = _teamOptions();
    return AppField(
      form: _form,
      name: 'teamId',
      label: 'Response Team',
      help:
          'Choosing a team selects all its active members below. You can still '
          'change them.',
      child: SearchableSelect(
        options: options,
        value: _draft.teamId,
        onChanged: _chooseTeam,
        clearable: true,
        enabled: _draft.stateId != null,
        placeholder: _draft.stateId == null
            ? 'Select a state first'
            : options.isEmpty
            ? 'No active team in this state'
            : 'No team (pick people below)',
        searchHint: 'Search teams…',
      ),
    );
  }

  Widget _membersField() {
    final error = _users.error;
    final users = _users.data ?? (error == null ? null : const <PickerUser>[]);
    final shown = {for (final user in users ?? const <PickerUser>[]) user.id};
    final selected = _draft.memberIds;
    final outside = selected.difference(shown).length;
    return AppField(
      form: _form,
      name: 'memberIds',
      label: 'Members',
      required: true,
      labelTrailing: MutedText(
        '${selected.length} selected'
        '${outside > 0 ? ' ($outside not in this list)' : ''}',
        style: kTextXs.tabular,
      ),
      child: MembersField(
        users: users,
        emptyText: error != null
            ? errorText(error)
            : _draft.stateId == null && !_allStates
            ? 'Select a state to see its users.'
            : 'No active users found.',
        selected: selected,
        names: _names,
        allStates: _allStates,
        onAllStates: _setAllStates,
        onToggle: _toggleMember,
        onRemove: (id) => _pick('memberIds', () => _draft.memberIds.remove(id)),
      ),
    );
  }

  Widget _editorField() {
    final options = lookupOptions(_editors.data ?? []);
    final saved = _record?.editor;
    if (saved != null && !options.any((o) => o.value == saved.id)) {
      options.add(Option(saved.id, saved.name));
    }
    return AppField(
      form: _form,
      name: 'editorUserId',
      label: 'Editor of the minutes',
      help:
          'Approves or rejects each AI suggestion. Only approved items are in '
          'the minutes.',
      child: SearchableSelect(
        options: options,
        value: _draft.editorUserId,
        onChanged: (id) =>
            _pick('editorUserId', () => _draft.editorUserId = id),
        clearable: true,
        enabled: _draft.stateId != null,
        placeholder: _draft.stateId == null
            ? 'Select a state first'
            : 'You (when you may review minutes)',
      ),
    );
  }

  Widget _notifyFields() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      Text('Notify by', style: kTextSm.medium),
      SwitchRow(
        label: 'Email',
        description: 'Members and guests',
        value: _draft.notifyEmail,
        onChanged: (on) => _pick('notifyEmail', () => _draft.notifyEmail = on),
      ),
      SwitchRow(
        label: 'SMS',
        description: 'Members, and guests with a mobile',
        value: _draft.notifySms,
        onChanged: (on) => _pick('notifySms', () => _draft.notifySms = on),
      ),
      if (context.watch<Console>().frame?.whatsappEnabled ?? false)
        SwitchRow(
          label: 'WhatsApp',
          description: 'Members, and guests with a mobile',
          value: _draft.notifyWhatsapp,
          onChanged: (on) =>
              _pick('notifyWhatsapp', () => _draft.notifyWhatsapp = on),
        ),
      const MutedText(
        'Members are always told in SAHAYAK Notifications.',
        style: kTextXs,
      ),
    ],
  );
}

/// Two short fields next to each other; below each other when the text is too large for that.
class _Pair extends StatelessWidget {
  final Widget first;
  final Widget second;

  const _Pair(this.first, this.second);

  static const _maxTextScale = 1.2;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.textScalerOf(context).scale(1) > _maxTextScale) {
      return Column(spacing: 16, children: [first, second]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        Expanded(child: first),
        Expanded(child: second),
      ],
    );
  }
}
