import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/app_sheet.dart';
import 'package:sahayak_mobile/components/forms/app_field.dart';
import 'package:sahayak_mobile/components/forms/app_form.dart';
import 'package:sahayak_mobile/components/forms/date_time_pickers.dart';
import 'package:sahayak_mobile/components/forms/selects.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/models/incident.dart';
import 'package:sahayak_mobile/models/option.dart';
import 'package:sahayak_mobile/models/task_detail.dart';
import 'package:sahayak_mobile/screens/tasks/task_files.dart';
import 'package:sahayak_mobile/screens/tasks/task_rules.dart';
import 'package:sahayak_mobile/screens/tasks/tasks_constants.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/console.dart';
import 'package:sahayak_mobile/services/lookups.dart';
import 'package:sahayak_mobile/services/retry.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/format.dart';

/// The New task form. Closes with the id of the created task.
class NewTaskSheet extends StatefulWidget {
  final Incident incident;
  final String? districtId;
  final String source;

  const NewTaskSheet({
    super.key,
    required this.incident,
    required this.districtId,
    required this.source,
  });

  @override
  State<NewTaskSheet> createState() => _NewTaskSheetState();
}

class _NewTaskSheetState extends State<NewTaskSheet> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _files = <AttachedFile>[];
  String? _departmentId;
  late String? _districtId = widget.districtId;
  String? _ownerId;
  final _firstDeadline = defaultDeadline(DateTime.now());
  late String _day = _firstDeadline.day;
  late String _time = _firstDeadline.time;
  late String _source = widget.source;

  List<Option> _departments = const [];
  List<Option> _districts = const [];
  List<dynamic> _users = const [];
  bool _saving = false;

  // "dueAt" is the server's name: its message ("within 30 days") then shows under the time
  late final _form = AppForm(
    {
      'title': _titleError,
      'departmentId': () =>
          _departmentId == null ? 'Department is required.' : null,
      'districtId': () => _districtId == null ? 'District is required.' : null,
      'ownerUserId': () => _ownerId == null ? 'Owner is required.' : null,
      'dueDate': () => _day.isEmpty ? 'Deadline date is required.' : null,
      'dueAt': _timeError,
    },
    values: () => [
      _title.text,
      _description.text,
      _departmentId,
      _districtId,
      _ownerId,
      _day,
      _time,
      _source,
    ],
  );

  String? _titleError() => _title.text.trim().length < kTaskTitleMin
      ? 'Title must be at least $kTaskTitleMin characters.'
      : null;

  String? _timeError() {
    if (_time.isEmpty) return 'Deadline time is required.';
    if (_day.isEmpty || istToUtc(_day, _time).isAfter(DateTime.now())) {
      return null;
    }
    return 'The deadline must be in the future.';
  }

  @override
  void initState() {
    super.initState();
    _loadChoices();
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _form.dispose();
    super.dispose();
  }

  Future<void> _loadChoices() async {
    final query = {'stateId': widget.incident.stateId};
    Future<void> load(String type, void Function(List<dynamic> rows) show) =>
        withRetries(() => fetchLookup(type, query: query)).then((rows) {
          if (mounted) setState(() => show(rows));
        });

    try {
      // Each list shows as soon as it is there, also when another one fails
      await Future.wait([
        load('departments', (rows) => _departments = lookupOptions(rows)),
        load('districts', (rows) => _districts = lookupOptions(rows)),
        load('users', (rows) => _users = rows),
      ]);
    } catch (e) {
      if (mounted) showErrorToast(e);
    }
  }

  /// People of the chosen department first.
  List<Option> get _people {
    final department = _departments
        .where((d) => d.value == _departmentId)
        .firstOrNull
        ?.label;
    bool isFirst(dynamic user) =>
        department != null && user['department'] == department;
    return [
      for (final user in [
        ..._users.where(isFirst),
        ..._users.where((user) => !isFirst(user)),
      ])
        Option(
          user['id'],
          user['label'],
          description: joinDots([user['department'], user['district']]),
        ),
    ];
  }

  String? get _ownerContact {
    final owner = _users.where((user) => user['id'] == _ownerId).firstOrNull;
    return owner == null
        ? null
        : '${owner['email']} · ${maskMobile(owner['mobile'])}';
  }

  Future<void> _save() async {
    if (!_form.validate()) return;
    setState(() => _saving = true);
    final description = _description.text.trim();
    try {
      final task = TaskDetail.fromJson(
        await api.post('/tasks', {
          'incidentId': widget.incident.id,
          'title': _title.text.trim(),
          'description': description.isEmpty ? null : description,
          'departmentId': _departmentId,
          'districtId': _districtId,
          'ownerUserId': _ownerId,
          'dueAt': istToUtc(_day, _time).toIso8601String(),
          'source': _source,
          'fileIds': [for (final file in _files) ?file.id],
        }),
      );
      showToast(
        'Task ${task.code} created. ${task.ownerName} was told by SAHAYAK Notifications and email.',
      );
      if (!mounted) return;
      context.read<Console>().refresh();
      Navigator.pop(context, task.id);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _form.showError(e);
    }
  }

  void _pick(String field, VoidCallback change) {
    setState(change);
    _form.picked(field);
  }

  Widget _select(
    String field,
    String label,
    List<Option> options,
    String? value,
    ValueChanged<String?> onChanged, {
    required String placeholder,
    String? help,
  }) => AppField(
    form: _form,
    name: field,
    label: label,
    required: true,
    help: help,
    child: SearchableSelect(
      options: options,
      value: value,
      placeholder: placeholder,
      onChanged: (id) => _pick(field, () => onChanged(id)),
    ),
  );

  /// Two fields below each other, on a wide screen side by side.
  List<Widget> _pair(Widget first, Widget second) =>
      MediaQuery.sizeOf(context).width >= kWideWidth
      ? [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 16,
            children: [
              Expanded(child: first),
              Expanded(child: second),
            ],
          ),
        ]
      : [first, second];

  @override
  Widget build(BuildContext context) => FormSheet(
    title: 'New task',
    description:
        '${widget.incident.code} · ${widget.incident.name}. One owner, one deadline; the owner is told at once and reminded until it is done.',
    form: _form,
    isDirty: _files.any((file) => file.id != null),
    saving: _saving || _files.any((file) => file.isUploading),
    onSave: _save,
    saveLabel: 'Create task',
    children: [
      AppTextField(
        form: _form,
        name: 'title',
        label: 'Title',
        controller: _title,
        required: true,
        maxLength: kTaskTitleMax,
        hint: 'e.g. Drinking water, 38 KL to Majuli camps',
        capitalization: TextCapitalization.sentences,
      ),
      AppTextField(
        form: _form,
        name: 'description',
        label: 'Description',
        controller: _description,
        lines: 3,
        maxLength: kTaskDescriptionMax,
        capitalization: TextCapitalization.sentences,
      ),
      ..._pair(
        _select(
          'departmentId',
          'Department',
          _departments,
          _departmentId,
          (id) => _departmentId = id,
          placeholder: 'Select a department',
        ),
        _select(
          'districtId',
          'District',
          _districts,
          _districtId,
          (id) => _districtId = id,
          placeholder: 'Select a district',
        ),
      ),
      _select(
        'ownerUserId',
        'Owner',
        _people,
        _ownerId,
        (id) => _ownerId = id,
        placeholder: 'Select a person',
        help: _ownerContact,
      ),
      ..._pair(
        AppField(
          form: _form,
          name: 'dueDate',
          label: 'Deadline date',
          required: true,
          child: DateInput(
            value: _day,
            min: todayIst(),
            onChanged: (day) {
              _pick('dueDate', () => _day = day);
              _form.changed(
                'dueAt',
              ); // the time may now be in the past, or no longer
            },
          ),
        ),
        AppField(
          form: _form,
          name: 'dueAt',
          label: 'Deadline time',
          required: true,
          child: TimeInput(
            value: _time,
            onChanged: (time) => _pick('dueAt', () => _time = time),
          ),
        ),
      ),
      AppField(
        form: _form,
        name: 'source',
        label: 'Source',
        required: true,
        child: AppSelect(
          options: [
            for (final source in kTaskFormSources)
              Option(source, kTaskSourceLabels[source]!),
          ],
          value: _source,
          onChanged: (source) => _pick('source', () => _source = source),
        ),
      ),
      TaskFiles(files: _files, onChanged: () => setState(() {})),
    ],
  );
}
