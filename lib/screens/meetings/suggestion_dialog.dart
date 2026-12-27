import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_dialog.dart';
import 'package:sahayak_mobile/components/app_tabs.dart';
import 'package:sahayak_mobile/components/forms/app_text_input.dart';
import 'package:sahayak_mobile/components/forms/date_time_pickers.dart';
import 'package:sahayak_mobile/components/forms/labeled_field.dart';
import 'package:sahayak_mobile/components/forms/selects.dart';
import 'package:sahayak_mobile/components/saves_in_place.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/models/meeting.dart';
import 'package:sahayak_mobile/models/option.dart';
import 'package:sahayak_mobile/models/suggestion.dart';
import 'package:sahayak_mobile/screens/meetings/meetings_constants.dart';
import 'package:sahayak_mobile/screens/meetings/room_writes.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/live_query.dart';
import 'package:sahayak_mobile/services/lookups.dart';
import 'package:sahayak_mobile/utils/format.dart';

enum _Mode { add, approve, edit }

/// A new decision or action item, written by the editor.
Future<void> addMinutesPoint(
  BuildContext context,
  LiveQuery<MeetingRoom> query,
) => showAppDialog(context, (_) => _SuggestionDialog(query, _Mode.add));

/// Changes a suggestion and approves it.
Future<void> approveWithEdits(
  BuildContext context,
  LiveQuery<MeetingRoom> query,
  Suggestion item,
) => showAppDialog(
  context,
  (_) => _SuggestionDialog(query, _Mode.approve, item: item),
);

/// Changes an item without approving it. With [applyChange] the fields already hold what was
/// said later in the meeting.
Future<void> editMinutesItem(
  BuildContext context,
  LiveQuery<MeetingRoom> query,
  Suggestion item, {
  bool applyChange = false,
}) => showAppDialog(
  context,
  (_) => _SuggestionDialog(
    query,
    _Mode.edit,
    item: item,
    applyChange: applyChange,
  ),
);

/// What the server takes to approve or change an item.
Map<String, dynamic> suggestionBody({
  required String text,
  required String? ownerId,
  required DateTime? dueAt,
  required String? districtId,
}) => {
  'text': text,
  'ownerUserId': ownerId,
  'dueAt': dueAt?.toIso8601String(),
  'districtId': districtId,
};

class _SuggestionDialog extends StatefulWidget {
  final LiveQuery<MeetingRoom> query;
  final _Mode mode;

  /// Null when adding.
  final Suggestion? item;
  final bool applyChange;

  const _SuggestionDialog(
    this.query,
    this.mode, {
    this.item,
    this.applyChange = false,
  });

  @override
  State<_SuggestionDialog> createState() => _SuggestionDialogState();
}

class _SuggestionDialogState extends State<_SuggestionDialog>
    with SavesInPlace {
  static const _kinds = ['ACTION', 'DECISION'];

  late final _item = widget.item;
  late final _change = widget.applyChange ? _item?.pendingChange : null;
  late final _room = widget.query.data!;
  late String _kind = _item?.kind ?? _kinds.first;
  late final _text = TextEditingController(text: _change?.text ?? _item?.text);
  late String? _ownerId = (_change?.owner ?? _item?.owner)?.id;
  late String? _districtId = _item?.district?.id;
  String _date = '';
  String _time = '';

  late final LiveQuery<List<dynamic>> _users;
  late final LiveQuery<List<dynamic>> _districts;

  bool get _isAction => _kind == 'ACTION';
  bool get _isDueHalf => _date.isEmpty != _time.isEmpty;

  LiveQuery<List<dynamic>> _lookup(String type) =>
      LiveQuery(() => fetchLookup(type, query: {'stateId': _room.stateId}));

  @override
  void initState() {
    super.initState();
    _users = _lookup('users');
    _districts = _lookup('districts');
    final dueAt = _change?.dueAt ?? _item?.dueAt;
    if (dueAt == null) return;
    final due = istParts(dueAt);
    _date = due.day;
    _time = due.time;
  }

  @override
  void dispose() {
    _text.dispose();
    _users.dispose();
    _districts.dispose();
    super.dispose();
  }

  void _chooseOwner(String? id) => setState(() {
    _ownerId = id;
    if (id == null || _districtId != null) return;
    final own = _users.data!.firstWhere((user) => user['id'] == id);
    final known = {
      for (final row in _districts.data ?? const []) row['id'] as String,
    };
    _districtId = [
      own['districtId'],
      _room.incidentDistrictId,
    ].where(known.contains).firstOrNull;
  });

  Future<void> _save() => saveAndClose(() async {
    final body = suggestionBody(
      text: _text.text.trim(),
      ownerId: _isAction ? _ownerId : null,
      dueAt: _isAction && _date.isNotEmpty ? istToUtc(_date, _time) : null,
      districtId: _isAction ? _districtId : null,
    );
    final path = '/meeting-suggestions/${_item?.id}';
    await widget.query.show(switch (widget.mode) {
      _Mode.add => api.post('/meetings/${_room.meeting.id}/minutes/items', {
        ...body,
        'kind': _kind,
      }),
      _Mode.approve => api.post('$path/approve', body),
      _Mode.edit => api.patch(path, body),
    });
    final task = _item?.task?.name;
    showToast(switch (widget.mode) {
      _Mode.add => '${kSuggestionKindLabels[_kind]} added to the minutes.',
      _Mode.approve => 'Approved. It is in the minutes.',
      _Mode.edit when task != null =>
        'Saved. Task $task was changed too; its owner is told about a new '
            'owner or deadline.',
      _Mode.edit => 'Saved.',
    });
  });

  String get _title => switch (widget.mode) {
    _Mode.add => 'Add a point to the minutes',
    _Mode.approve => 'Approve ${kSuggestionKindLabels[_kind]!.toLowerCase()}',
    _Mode.edit => 'Edit item',
  };

  String get _description => [
    if (widget.mode == _Mode.add)
      'It goes into the minutes at once, approved by you.',
    _isAction
        ? 'An action item needs an owner, a due time and a district before it '
              'can become a task.'
        : 'Approved decisions appear in the minutes for everyone.',
    if (_isAction && _item?.heardOwner != null)
      'Heard as owner: “${_item!.heardOwner}”.',
    if (_item?.task != null)
      'This item is task ${_item!.task!.name}: saving changes the task too, '
          'and its owner is told.',
  ].join(' ');

  @override
  Widget build(BuildContext context) {
    final isReady = _text.text.trim().isNotEmpty && !_isDueHalf;
    return AppDialog(
      title: _title,
      description: _description,
      busy: isSaving,
      actions: [
        AppButton(
          switch (widget.mode) {
            _Mode.add => 'Add to minutes',
            _Mode.approve => 'Approve',
            _Mode.edit => 'Save',
          },
          busy: isSaving,
          onPressed: isReady ? _save : null,
        ),
        AppButton(
          'Cancel',
          kind: ButtonKind.outline,
          onPressed: isSaving ? null : () => Navigator.pop(context),
        ),
      ],
      children: [
        if (widget.mode == _Mode.add)
          AppTabs(
            isWide: true,
            labels: [for (final kind in _kinds) kSuggestionKindLabels[kind]!],
            selected: _kinds.indexOf(_kind),
            onChanged: (tab) => setState(() => _kind = _kinds[tab]),
          ),
        LabeledField(
          'Text',
          required: true,
          child: AppTextInput(
            controller: _text,
            label: 'Text',
            lines: 3,
            maxLength: kSuggestionTextLength,
            showCount: false,
            onChanged: (_) => setState(() {}),
          ),
        ),
        if (_isAction) ..._actionFields(),
        if (_isDueHalf)
          const ErrorLine('Pick both a due date and a time, or neither.'),
        if (saveError != null) ErrorLine(saveError!),
      ],
    );
  }

  List<Widget> _actionFields() => [
    LabeledField(
      'Owner',
      child: ListenableBuilder(
        listenable: _users,
        builder: (context, _) => SearchableSelect(
          options: [
            for (final user in _users.data ?? const [])
              Option(
                user['id'],
                user['label'],
                description: user['department'],
              ),
          ],
          value: _ownerId,
          onChanged: _chooseOwner,
          clearable: true,
          placeholder: 'Select a person',
          searchHint: 'Search users…',
        ),
      ),
    ),
    LabeledField(
      'Due date',
      child: DateInput(
        value: _date,
        min: todayIst(),
        onChanged: (date) => setState(() => _date = date),
      ),
    ),
    LabeledField(
      'Due time (IST)',
      child: TimeInput(
        value: _time,
        clearable: true,
        onChanged: (time) => setState(() => _time = time),
      ),
    ),
    LabeledField(
      'District',
      child: ListenableBuilder(
        listenable: _districts,
        builder: (context, _) => SearchableSelect(
          options: lookupOptions(_districts.data ?? const []),
          value: _districtId,
          onChanged: (id) => setState(() => _districtId = id),
          clearable: true,
          placeholder: 'Choose the district',
          searchHint: 'Search districts…',
        ),
      ),
    ),
  ];
}
