import 'package:file_picker/file_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_sheet.dart';
import 'package:sahayak_mobile/components/badges.dart';
import 'package:sahayak_mobile/components/export_button.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/components/skeleton.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/models/task_detail.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/screens/tasks/file_row.dart';
import 'package:sahayak_mobile/screens/tasks/task_comments.dart';
import 'package:sahayak_mobile/screens/tasks/task_dialogs.dart';
import 'package:sahayak_mobile/screens/tasks/task_rules.dart';
import 'package:sahayak_mobile/screens/tasks/tasks_constants.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/console.dart';
import 'package:sahayak_mobile/services/live_query.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/format.dart';

/// The open card: buttons, details, files, reminders, comments and history.
class TaskSheet extends StatefulWidget {
  final String taskId;

  const TaskSheet(this.taskId, {super.key});

  @override
  State<TaskSheet> createState() => _TaskSheetState();
}

class _TaskSheetState extends State<TaskSheet> {
  late final _path = '/tasks/${widget.taskId}';
  late final _task = LiveQuery<TaskDetail>(
    () async => TaskDetail.fromJson(await api.get(_path)),
    interval: () => kTaskPoll,
    refreshOn: (event) => switch (event['type']) {
      'task' => (event['taskIds'] as List).contains(widget.taskId),
      'ready' || 'resync' => true,
      _ => false,
    },
  );

  /// The button whose call is running.
  String? _busy;

  @override
  void dispose() {
    _task.dispose();
    super.dispose();
  }

  /// Runs the change of a button; an error becomes a toast.
  Future<void> _run(
    String button,
    Future<TaskDetail?> Function() change,
  ) async {
    setState(() => _busy = button);
    try {
      _show(await change());
    } catch (e) {
      showToast(errorDetail(e), kind: ToastKind.error);
    }
    if (mounted) setState(() => _busy = null);
  }

  /// Shows the task a change returned; null = nothing changed.
  void _show(TaskDetail? changed) {
    if (changed == null || !mounted) return;
    _task.setData(changed);
    context.read<Console>().refresh(); // the count of late tasks in the menu
  }

  Future<void> _move(TaskDetail task, String to) async {
    if (to == 'BLOCKED' || to == 'DONE') {
      return _show(await showMoveDialog(context, task, to));
    }
    await _run(to, () => moveTask(task, to));
  }

  Future<TaskDetail> _remind() async {
    final json = await api.post('$_path/remind');
    final task = TaskDetail.fromJson(json);
    final String? via = json['remindedVia'];
    final String? notSent = json['notSent'];
    if (via != null) {
      final held = notSent == null ? '' : ' ($notSent)';
      showToast('${task.ownerName} was reminded by ${channelText(via)}$held.');
    } else {
      showToast(
        notSent == null
            ? '${task.ownerName} has no way to be reminded.'
            : '${task.ownerName} was not reminded: $notSent.',
        kind: ToastKind.warning,
      );
    }
    return task;
  }

  Future<TaskDetail?> _attach() async {
    final file = await FilePicker.pickFile();
    if (file == null) return null;
    // The server checks the rest; a huge file must not be read into memory first
    if (isTooLarge(await file.length())) {
      showToast(kFileTooLarge, kind: ToastKind.error);
      return null;
    }
    final json = await api.upload(
      '$_path/files',
      file.name,
      await file.readAsBytes(),
    );
    showToast('File attached.');
    return TaskDetail.fromJson(json);
  }

  Future<void> _addComment(String text) async {
    final json = await api.post('$_path/comments', {'text': text});
    if (mounted) _task.setData(TaskDetail.fromJson(json));
  }

  void _openMeeting(String id) {
    final router = GoRouter.of(context);
    Navigator.pop(context);
    router.go('$kMeetingsPath/$id');
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _task,
    builder: (context, _) {
      final task = _task.data;
      if (task == null) return _placeholder();

      final deadline = deadlineText(task);
      return AppSheet(
        overline: _overline(task),
        title: task.title,
        description:
            '${deadline.text} · deadline ${formatDateTime(task.dueAt)}',
        descriptionStyle: deadline.overdue
            ? kTextSm.semibold.colored(context.colors.destructive)
            : kTextSm,
        gap: 24,
        children: [
          if (task.nextStatuses.isNotEmpty ||
              task.backStatuses.isNotEmpty ||
              task.canRemind ||
              task.canEdit)
            _buttons(task),
          _Details(task),
          if (task.status == 'BLOCKED' && task.blockedReason != null)
            _Note('Blocked: ${task.blockedReason}', Tone.danger),
          if (task.doneNote != null)
            _Note('Done: ${task.doneNote}', Tone.success),
          if (task.files.isNotEmpty)
            _Section(
              'Files',
              Column(
                spacing: 4,
                children: [
                  for (final file in task.files)
                    FileRow(
                      file.name,
                      trailing: [
                        MutedText(formatBytes(file.sizeBytes), style: kTextXs),
                        AppIconButton(
                          LucideIcons.download,
                          label: 'Download ${file.name}',
                          size: 28,
                          onPressed: () =>
                              downloadFile('/files/${file.id}/download'),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          if (task.ladder.isNotEmpty)
            _Section('Reminder tracker', _ReminderTracker(task.ladder)),
          _Section(
            'Comments',
            TaskComments(
              comments: task.comments,
              onAdd: task.canComment ? _addComment : null,
            ),
          ),
          _Section('History', _History(task.events)),
        ],
      );
    },
  );

  Widget _placeholder() => AppSheet(
    title: 'Task',
    description: 'Loading…',
    gap: 12,
    children: _task.error != null
        ? [
            Text(
              errorDetail(_task.error!),
              style: kTextSm.colored(context.colors.destructive),
            ),
          ]
        : const [
            Skeleton(height: 20, widthFactor: 2 / 3),
            Skeleton(height: 96),
          ],
  );

  Widget _overline(TaskDetail task) {
    final meeting = task.sourceMeeting;
    final source = '${task.code} · ${kTaskSourceLabels[task.source]}';
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        MutedText(meeting == null ? source : '$source:', style: kTextXs),
        if (meeting != null)
          Semantics(
            link: true,
            child: InkWell(
              onTap: () => _openMeeting(meeting.id),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  meeting.title,
                  style: kTextXs.medium.colored(context.colors.primary),
                ),
              ),
            ),
          ),
        StatusBadge(
          kTaskStatusLabels[task.status]!,
          tone: kTaskStatusTones[task.status]!,
        ),
        if (task.escalationCount > 0)
          StatusBadge(
            'Escalated L${task.escalationCount}',
            tone: Tone.danger,
            dot: false,
          ),
      ],
    );
  }

  /// Only the buttons this user may use. One change at a time.
  Widget _buttons(TaskDetail task) {
    AppButton button(
      String id,
      String label,
      VoidCallback onPressed, {
      IconData? icon,
      ButtonKind kind = ButtonKind.outline,
    }) => AppButton(
      label,
      icon: icon,
      kind: kind,
      size: ButtonSize.small,
      busy: _busy == id,
      onPressed: _busy == null ? onPressed : null,
    );

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final to in task.nextStatuses)
          button(
            to,
            taskActionLabel(task.status, to),
            () => _move(task, to),
            kind: to == 'BLOCKED' ? ButtonKind.outline : ButtonKind.primary,
          ),
        for (final to in task.backStatuses)
          button(
            'back-$to',
            'Move back to ${kTaskStatusLabels[to]}',
            () async =>
                _show(await showMoveDialog(context, task, to, back: true)),
            icon: LucideIcons.undo2,
          ),
        if (task.canRemind)
          button(
            'remind',
            'Remind owner now',
            () => _run('remind', _remind),
            icon: LucideIcons.bellRing,
          ),
        if (task.canEdit && task.status != 'DONE')
          button(
            'reassign',
            'Reassign',
            () async => _show(await showReassignDialog(context, task)),
            icon: LucideIcons.arrowRightLeft,
          ),
        if (task.canEdit)
          button(
            'attach',
            'Attach file',
            () => _run('attach', _attach),
            icon: LucideIcons.paperclip,
          ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final Widget child;

  const _Section(this.title, this.child);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      Semantics(header: true, child: Text(title, style: kTextSm.semibold)),
      child,
    ],
  );
}

class _Details extends StatelessWidget {
  final TaskDetail task;

  const _Details(this.task);

  @override
  Widget build(BuildContext context) {
    final owner = joinDots([
      task.ownerDesignation,
      task.ownerDepartment,
      task.ownerMobile,
    ]);
    return Column(
      spacing: 8,
      children: [
        _row(context, 'Incident', task.incidentTitle),
        _row(context, 'District', task.districtName),
        _row(context, 'Department', task.departmentName),
        _row(context, 'Owner', task.ownerName, small: owner),
        _row(context, 'Deadline', formatDateTime(task.dueAt)),
        if (task.acknowledgedAt != null)
          _row(context, 'Acknowledged', formatDateTime(task.acknowledgedAt)),
        if (task.doneAt != null)
          _row(context, 'Done', formatDateTime(task.doneAt)),
        if (task.createdBy != null)
          _row(context, 'Created by', task.createdBy!),
        if (task.description != null)
          _row(context, 'Description', task.description!),
      ],
    );
  }

  Widget _row(
    BuildContext context,
    String label,
    String value, {
    String? small,
  }) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 8,
    children: [
      SizedBox(
        width: MediaQuery.textScalerOf(context).scale(120),
        child: MutedText(label),
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: kTextSm),
            if (small != null) MutedText(small, style: kTextXs),
          ],
        ),
      ),
    ],
  );
}

class _Note extends StatelessWidget {
  final String text;
  final Tone tone;

  const _Note(this.text, this.tone);

  @override
  Widget build(BuildContext context) {
    final (fill, color) = tone.colors(context.colors);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(kRadiusLg),
      ),
      child: Text(text, style: kTextSm.colored(color)),
    );
  }
}

/// The newest reminder; the earlier ones open on a tap.
class _ReminderTracker extends StatefulWidget {
  final List<LadderStep> steps;

  const _ReminderTracker(this.steps);

  @override
  State<_ReminderTracker> createState() => _ReminderTrackerState();
}

class _ReminderTrackerState extends State<_ReminderTracker> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final [newest, ...earlier] = widget.steps;
    if (earlier.isEmpty) return _step(newest);

    final primary = context.colors.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Semantics(
          button: true,
          expanded: _open,
          child: InkWell(
            onTap: () => setState(() => _open = !_open),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Expanded(child: _step(newest)),
                Text(
                  _open ? 'Hide' : '${earlier.length} earlier',
                  style: kTextXs.colored(primary),
                ),
                AnimatedRotation(
                  turns: _open ? 0.5 : 0,
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : kFast,
                  child: Icon(LucideIcons.chevronDown, color: primary),
                ),
              ],
            ),
          ),
        ),
        if (_open)
          _LinedList(spacing: 8, children: [for (final s in earlier) _step(s)]),
      ],
    );
  }

  Widget _step(LadderStep step) => _TextWithSmall(
    '${step.step}. ${step.label}',
    joinDots([formatDateTime(step.at), step.detail]),
  );
}

class _History extends StatelessWidget {
  final List<TaskEvent> events;

  const _History(this.events);

  @override
  Widget build(BuildContext context) => _LinedList(
    spacing: 12,
    children: [
      for (final event in events)
        _TextWithSmall(
          event.text,
          joinDots([
            formatDateTime(event.at),
            event.actorName ?? 'System',
            if (event.channel != null) channelText(event.channel!),
          ]),
        ),
    ],
  );
}

class _TextWithSmall extends StatelessWidget {
  final String text;
  final String small;

  const _TextWithSmall(this.text, this.small);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(text, style: kTextSm),
      MutedText(small, style: kTextXs),
    ],
  );
}

/// Rows behind a thin line on the left.
class _LinedList extends StatelessWidget {
  final double spacing;
  final List<Widget> children;

  const _LinedList({required this.spacing, required this.children});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.only(left: 16),
    decoration: BoxDecoration(
      border: Border(left: BorderSide(color: context.colors.border)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: spacing,
      children: children,
    ),
  );
}
