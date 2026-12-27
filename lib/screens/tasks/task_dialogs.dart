import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_dialog.dart';
import 'package:sahayak_mobile/components/forms/app_field.dart';
import 'package:sahayak_mobile/components/forms/app_text_input.dart';
import 'package:sahayak_mobile/components/forms/selects.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/models/option.dart';
import 'package:sahayak_mobile/models/task_card.dart';
import 'package:sahayak_mobile/models/task_detail.dart';
import 'package:sahayak_mobile/screens/tasks/task_rules.dart';
import 'package:sahayak_mobile/screens/tasks/tasks_constants.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/lookups.dart';
import 'package:sahayak_mobile/services/retry.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// Moves a task to the status [to] and says so. [words] is the reason or note from the dialog.
Future<TaskDetail> moveTask(
  TaskCard task,
  String to, {
  bool back = false,
  String? words,
}) async {
  final field = back || to == 'BLOCKED' ? 'reason' : 'note';
  final path = '/tasks/${task.id}/${back ? 'move-back' : 'status'}';
  final moved = TaskDetail.fromJson(
    await api.post(path, {'status': to, field: ?words?.trim()}),
  );
  final status = kTaskStatusLabels[moved.status];
  showToast(
    back
        ? '${moved.code} moved back to $status. ${moved.ownerName} was told.'
        : '${moved.code} is now $status.',
  );
  return moved;
}

/// Asks for the reason or note of a move, then moves the task. Null when cancelled.
/// From the board ([onBoard]) the dialog also names the task.
Future<TaskDetail?> showMoveDialog(
  BuildContext context,
  TaskCard task,
  String to, {
  bool back = false,
  bool onBoard = false,
}) => showAppDialog(
  context,
  (_) => _MoveDialog(task: task, to: to, back: back, onBoard: onBoard),
);

/// Asks for a new owner. Null when cancelled.
Future<TaskDetail?> showReassignDialog(BuildContext context, TaskDetail task) =>
    showAppDialog(context, (_) => _ReassignDialog(task));

/// A small dialog that saves with [save] and closes with its answer. An error is shown inside.
class _SaveDialog extends StatefulWidget {
  final String title;
  final String description;
  final String saveLabel;
  final bool destructive;

  /// Null = not ready to save.
  final Future<TaskDetail> Function()? save;
  final List<Widget> children;

  const _SaveDialog({
    required this.title,
    required this.description,
    required this.saveLabel,
    this.destructive = false,
    required this.save,
    required this.children,
  });

  @override
  State<_SaveDialog> createState() => _SaveDialogState();
}

class _SaveDialogState extends State<_SaveDialog> {
  bool _busy = false;
  String? _error;

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final saved = await widget.save!();
      if (mounted) Navigator.pop(context, saved);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = errorDetail(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) => AppDialog(
    title: widget.title,
    description: widget.description,
    busy: _busy,
    actions: [
      AppButton(
        widget.saveLabel,
        kind: widget.destructive ? ButtonKind.destructive : ButtonKind.primary,
        busy: _busy,
        onPressed: widget.save == null ? null : _save,
      ),
      AppButton(
        'Cancel',
        kind: ButtonKind.outline,
        onPressed: _busy ? null : () => Navigator.pop(context),
      ),
    ],
    children: [
      ...widget.children,
      if (_error != null)
        Semantics(
          liveRegion: true,
          child: Text(
            _error!,
            style: kTextSm.colored(context.colors.destructive),
          ),
        ),
    ],
  );
}

/// A label above a control of a dialog.
class _Labelled extends StatelessWidget {
  final String label;
  final bool required;
  final Widget child;

  const _Labelled(this.label, {this.required = false, required this.child});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      FieldLabel(label, required: required),
      child,
    ],
  );
}

class _MoveDialog extends StatefulWidget {
  final TaskCard task;
  final String to;
  final bool back;
  final bool onBoard;

  const _MoveDialog({
    required this.task,
    required this.to,
    required this.back,
    required this.onBoard,
  });

  @override
  State<_MoveDialog> createState() => _MoveDialogState();
}

class _MoveDialogState extends State<_MoveDialog> {
  final _words = TextEditingController();

  @override
  void dispose() {
    _words.dispose();
    super.dispose();
  }

  (String, String) get _labelAndHint => switch (widget.to) {
    _ when widget.back => (
      'Reason',
      'Say why the task moves back. The owner is told, and the reason goes in the history.',
    ),
    'BLOCKED' => (
      'Reason',
      'Say what is stopping the work. The reason shows on the card.',
    ),
    'DONE' => ('Note', 'Add a short note on what was done (optional).'),
    _ => (
      'Comment',
      'Add a comment for the owner and the officers (optional).',
    ),
  };

  @override
  Widget build(BuildContext context) {
    final _MoveDialog(:task, :to, :back, :onBoard) = widget;
    final (label, hint) = _labelAndHint;
    final title =
        '${back ? 'Move back to' : 'Move to'} ${kTaskStatusLabels[to]}';
    final isBlocked = !back && to == 'BLOCKED';
    return _SaveDialog(
      title: title,
      description: onBoard ? '${task.code} ${task.title}. $hint' : hint,
      saveLabel: title,
      destructive: isBlocked,
      save: isReasonEnough(_words.text, to, back: back)
          ? () => moveTask(task, to, back: back, words: _words.text)
          : null,
      children: [
        _Labelled(
          label,
          required: back || isBlocked,
          child: AppTextInput(
            controller: _words,
            label: label,
            lines: 3,
            maxLength: kTaskNoteMax,
            autofocus: true,
            capitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
          ),
        ),
      ],
    );
  }
}

class _ReassignDialog extends StatefulWidget {
  final TaskDetail task;

  const _ReassignDialog(this.task);

  @override
  State<_ReassignDialog> createState() => _ReassignDialogState();
}

class _ReassignDialogState extends State<_ReassignDialog> {
  final _reason = TextEditingController();
  List<Option> _people = const [];
  String? _owner;

  @override
  void initState() {
    super.initState();
    _loadPeople();
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _loadPeople() async {
    try {
      final users = await withRetries(
        () => fetchLookup('users', query: {'stateId': widget.task.stateId}),
      );
      if (!mounted) return;
      setState(
        () => _people = [
          for (final user in users)
            if (user['id'] != widget.task.ownerId)
              Option(
                user['id'],
                user['label'],
                description: user['department'],
              ),
        ],
      );
    } catch (e) {
      if (mounted) showErrorToast(e);
    }
  }

  Future<TaskDetail> _reassign() async {
    final reason = _reason.text.trim();
    final task = TaskDetail.fromJson(
      await api.post('/tasks/${widget.task.id}/reassign', {
        'ownerUserId': _owner,
        'reason': reason.isEmpty ? null : reason,
      }),
    );
    showToast(
      '${task.code} now belongs to ${task.ownerName}. The reminder ladder starts again.',
    );
    return task;
  }

  @override
  Widget build(BuildContext context) => _SaveDialog(
    title: 'Reassign task',
    description: 'The new owner is told at once and the reminder ladder starts again. The old owner is told and their link stops working.',
    saveLabel: 'Reassign',
    save: _owner == null ? null : _reassign,
    children: [
      _Labelled(
        'New owner',
        required: true,
        child: SearchableSelect(
          options: _people,
          value: _owner,
          placeholder: 'Select a person',
          searchHint: 'Search users…',
          onChanged: (id) => setState(() => _owner = id),
        ),
      ),
      _Labelled(
        'Reason',
        child: AppTextInput(
          controller: _reason,
          label: 'Reason',
          lines: 2,
          maxLength: kTaskNoteMax,
          capitalization: TextCapitalization.sentences,
        ),
      ),
    ],
  );
}
