import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_card.dart';
import 'package:sahayak_mobile/components/forms/selects.dart';
import 'package:sahayak_mobile/components/layout/app_page.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/components/skeleton.dart';
import 'package:sahayak_mobile/components/states.dart';
import 'package:sahayak_mobile/models/incident.dart';
import 'package:sahayak_mobile/models/option.dart';
import 'package:sahayak_mobile/models/task_board.dart';
import 'package:sahayak_mobile/models/task_card.dart';
import 'package:sahayak_mobile/screens/tasks/task_columns.dart';
import 'package:sahayak_mobile/screens/tasks/task_dialogs.dart';
import 'package:sahayak_mobile/screens/tasks/task_rules.dart';
import 'package:sahayak_mobile/screens/tasks/task_sheets.dart';
import 'package:sahayak_mobile/screens/tasks/tasks_constants.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/console.dart';
import 'package:sahayak_mobile/services/live_query.dart';
import 'package:sahayak_mobile/services/lookups.dart';
import 'package:sahayak_mobile/services/retry.dart';
import 'package:sahayak_mobile/services/session.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// The task board of the chosen operation center.
class TasksScreen extends StatefulWidget {
  /// From a link such as /tasks?incident=x&task=y: the operation center and an open card.
  final String? linkedIncidentId;
  final String? linkedTaskId;

  const TasksScreen({super.key, this.linkedIncidentId, this.linkedTaskId});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  static const _me = 'me';

  /// A linked operation center that is not in the header (yet) is still shown here.
  late String? _linkedIncidentId = widget.linkedIncidentId;
  String? _incidentId;
  LiveQuery<TaskBoard>? _query;

  /// The last board, so that the title and its button stay while another filter loads.
  TaskBoard? _lastBoard;

  // Filters; '' = all
  String _assignee = '';
  String _departmentId = '';
  String _districtId = '';
  String _source = '';
  String? _stateId;
  List<Option> _departments = const [];
  List<Option> _districts = const [];

  @override
  void initState() {
    super.initState();
    _openLinkedTask();
  }

  /// Another link to this page, while it is open.
  @override
  void didUpdateWidget(TasksScreen old) {
    super.didUpdateWidget(old);
    if (widget.linkedIncidentId != old.linkedIncidentId) {
      _linkedIncidentId = widget.linkedIncidentId;
      _showIncident(context.read<Console>());
    }
    if (widget.linkedTaskId != old.linkedTaskId) _openLinkedTask();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _showIncident(context.watch<Console>());
  }

  void _openLinkedTask() {
    final taskId = widget.linkedTaskId;
    if (taskId == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _open(taskId);
    });
  }

  /// Loads the board of the linked operation center, or of the one in the header.
  void _showIncident(Console console) {
    final linked = _linkedIncidentId;
    if (linked != null && console.incidents.any((i) => i.id == linked)) {
      // Not now: other widgets that show the header's choice are being built
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _linkedIncidentId = null;
        console.select(linked);
      });
    }
    final id = linked ?? console.incident?.id;
    if (id == _incidentId) return;
    _incidentId = id;
    _lastBoard = null;
    _query?.dispose();
    _query = id == null
        ? null
        : (LiveQuery(
            _load,
            interval: () => kTaskPoll,
            refreshOn: (event) =>
                const {'task', 'ready', 'resync'}.contains(event['type']),
          )..addListener(_onBoard));
  }

  @override
  void dispose() {
    _query?.dispose();
    super.dispose();
  }

  Future<TaskBoard> _load() async => TaskBoard.fromJson(
    await api.get(
      '/tasks',
      query: {
        'incidentId': _incidentId,
        'departmentId': _departmentId,
        'districtId': _districtId,
        'source': _source,
      },
    ),
  );

  void _onBoard() {
    final board = _query!.data;
    setState(() => _lastBoard = board ?? _lastBoard);
    if (board != null && board.stateId != _stateId) _loadFilters(board.stateId);
  }

  Future<void> _loadFilters(String stateId) async {
    _stateId = stateId;
    try {
      final [departments, districts] = await Future.wait([
        withRetries(
          () => fetchLookup('departments', query: {'stateId': stateId}),
        ),
        withRetries(
          () => fetchLookup('districts', query: {'stateId': stateId}),
        ),
      ]);
      if (!mounted || stateId != _stateId) return;
      setState(() {
        _departments = lookupOptions(departments);
        _districts = lookupOptions(districts);
      });
    } catch (_) {
      // Without a message, as on the website; the next poll tries again
      if (stateId == _stateId) _stateId = null;
    }
  }

  void _filter(VoidCallback change) {
    change();
    _query!.reload();
  }

  Future<void> _open(String taskId) async {
    await openTask(context, taskId);
    if (mounted) _query?.refresh();
  }

  Future<void> _create(Incident incident) async {
    final id = await openNewTask(context, incident: incident);
    if (id != null && mounted) await _open(id);
  }

  Future<bool> _drop(TaskCard task, String to, {required bool back}) async {
    final moved = await showMoveDialog(
      context,
      task,
      to,
      back: back,
      onBoard: true,
    );
    if (moved == null || !mounted) return false;
    _query?.refresh();
    context.read<Console>().refresh();
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final console = context.watch<Console>();
    final query = _query;
    if (query == null) return _noIncident(console);

    final session = context.watch<Session>();
    final userId = session.user?.id;
    final board = query.data;
    final incident = console.incidents
        .where((i) => i.id == _incidentId)
        .firstOrNull;
    final header = PageHeader(
      title: 'Tasks',
      description: _lastBoard?.incidentTitle,
      actions: [
        if (incident != null && (_lastBoard?.canCreate ?? false))
          AppButton(
            'New task',
            icon: LucideIcons.plus,
            onPressed: () => _create(incident),
          ),
      ],
    );
    if (query.error != null) {
      return AppPage(
        children: [
          header,
          ErrorState(onRetry: query.refresh),
        ],
      );
    }

    final owner = _assignee == _me ? userId : _assignee;
    final shown = board?.tasks
        .where((task) => _assignee.isEmpty || task.ownerId == owner)
        .toList();
    Map<String, bool> movesOf(TaskCard task) => boardMoves(
      task,
      canForward: task.ownerId == userId || (board?.canEdit ?? false),
      canBack: session.can('tasks:reopen'),
    );
    final isEmpty =
        board != null &&
        board.tasks.isEmpty &&
        '$_departmentId$_districtId$_source'.isEmpty;

    return AppPage(
      slivers: [
        TaskColumns(
          tasks: shown,
          emptyText: _assignee.isEmpty ? 'No tasks' : 'None assigned here',
          movesOf: movesOf,
          onOpen: (task) => _open(task.id),
          onDrop: _drop,
        ),
        if (isEmpty)
          SliverToBoxAdapter(
            child: EmptyState(
              icon: LucideIcons.clipboardList,
              title: 'No tasks yet',
              description: board.canCreate
                  ? 'Create the first task: one owner, one deadline.'
                  : 'Tasks created for this operation center show here.',
            ),
          ),
      ],
      children: [
        header,
        _Summary(shown),
        const SizedBox(height: 12),
        _filters(board, userId),
        const SizedBox(height: 16),
        if (shown != null && shown.any((task) => movesOf(task).isNotEmpty))
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: MutedText(
              'Drag a card to another column to change its status, or click it to open it.',
              style: kTextXs,
            ),
          ),
      ],
    );
  }

  Widget _noIncident(Console console) => AppPage(
    children: [
      const PageHeader(
        title: 'Tasks',
        description: 'One owner, one deadline each; the reminder ladder chases owners until it is done.',
      ),
      AppCard(
        padding: EdgeInsets.zero,
        child: console.isLoading
            ? const Padding(
                padding: EdgeInsets.all(24),
                child: Skeleton(height: 24, widthFactor: 1 / 3),
              )
            : const EmptyState(
                icon: LucideIcons.shieldCheck,
                title: 'No active incident',
                description: 'Tasks belong to an operation center. When one is open, its tasks show here.',
              ),
      ),
    ],
  );

  /// Below each other on a phone, in a row on a wide screen.
  Widget _filters(TaskBoard? board, String? userId) {
    final label = Text(
      'Assigned to',
      style: kTextSm.medium.colored(context.colors.mutedForeground),
    );
    final assignee = Expanded(
      child: SearchableSelect(
        options: _assigneeOptions(board, userId),
        value: _assignee,
        searchHint: 'Search people…',
        onChanged: (value) => setState(() => _assignee = value ?? ''),
      ),
    );
    final others = [
      _select(
        'All departments',
        _departments,
        _departmentId,
        (id) => _departmentId = id,
      ),
      _select(
        'All districts',
        _districts,
        _districtId,
        (id) => _districtId = id,
      ),
      _select(
        'All sources',
        [
          for (final MapEntry(:key, :value) in kTaskSourceLabels.entries)
            Option(key, value),
        ],
        _source,
        (source) => _source = source,
      ),
    ];
    return MediaQuery.sizeOf(context).width >= kWideWidth
        ? Row(
            spacing: 8,
            children: [
              label,
              assignee,
              for (final filter in others) Expanded(child: filter),
            ],
          )
        : Column(
            spacing: 8,
            children: [
              Row(spacing: 8, children: [label, assignee]),
              ...others,
            ],
          );
  }

  Widget _select(
    String all,
    List<Option> options,
    String value,
    ValueChanged<String> onChanged,
  ) => AppSelect(
    options: [Option('', all), ...options],
    value: value,
    onChanged: (picked) => _filter(() => onChanged(picked)),
  );

  /// All, Me, then the other owners on this board by name.
  List<Option> _assigneeOptions(TaskBoard? board, String? userId) {
    final owners = {
      for (final task in board?.tasks ?? const <TaskCard>[])
        if (task.ownerId != userId) task.ownerId: task.ownerName,
    };
    final byName = owners.entries.toList()
      ..sort((a, b) => a.value.toLowerCase().compareTo(b.value.toLowerCase()));
    return [
      const Option('', 'All'),
      const Option(_me, 'Me'),
      for (final owner in byName) Option(owner.key, owner.value),
    ];
  }
}

/// "23 tasks · 9 past deadline"
class _Summary extends StatelessWidget {
  final List<TaskCard>? tasks;

  const _Summary(this.tasks);

  @override
  Widget build(BuildContext context) {
    final tasks = this.tasks;
    if (tasks == null) {
      return const Align(
        alignment: Alignment.centerLeft,
        child: Skeleton(height: 16, width: 160),
      );
    }
    final c = context.colors;
    final late = tasks.where((task) => deadlineText(task).overdue).length;
    return Semantics(
      liveRegion: true,
      child: Text.rich(
        TextSpan(
          style: kTextSm,
          children: [
            TextSpan(
              text: '${tasks.length} ${tasks.length == 1 ? 'task' : 'tasks'}',
              style: kTextSm.semibold,
            ),
            const TextSpan(text: ' · '),
            TextSpan(
              text: '$late past deadline',
              style: late > 0
                  ? kTextSm.semibold.colored(c.destructive)
                  : kTextSm.colored(c.mutedForeground),
            ),
          ],
        ),
      ),
    );
  }
}
