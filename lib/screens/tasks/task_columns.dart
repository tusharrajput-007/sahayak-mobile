import 'dart:async';
import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/badges.dart';
import 'package:sahayak_mobile/components/skeleton.dart';
import 'package:sahayak_mobile/models/task_card.dart';
import 'package:sahayak_mobile/screens/tasks/card_motion.dart';
import 'package:sahayak_mobile/components/dashed_box.dart';
import 'package:sahayak_mobile/screens/tasks/task_card_view.dart';
import 'package:sahayak_mobile/screens/tasks/task_rules.dart';
import 'package:sahayak_mobile/screens/tasks/tasks_constants.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// The five columns of the board as a sliver, and dragging cards between them.
///
/// Dragging is done here and not with Flutter's Draggable: the page must scroll while the
/// finger holds a card, the card must slide back after a drop on a wrong column, and a card
/// scrolled out of view must stay in the drag.
class TaskColumns extends StatefulWidget {
  /// Null = loading.
  final List<TaskCard>? tasks;

  /// Shown in a column without cards.
  final String emptyText;

  /// Where this user may drag a card, see [boardMoves].
  final Map<String, bool> Function(TaskCard task) movesOf;
  final void Function(TaskCard task) onOpen;

  /// Asks for the words and moves the task; true when it was moved.
  final Future<bool> Function(TaskCard task, String to, {required bool back})
  onDrop;

  const TaskColumns({
    super.key,
    required this.tasks,
    required this.emptyText,
    required this.movesOf,
    required this.onOpen,
    required this.onDrop,
  });

  @override
  State<TaskColumns> createState() => _TaskColumnsState();
}

class _TaskColumnsState extends State<TaskColumns>
    with SingleTickerProviderStateMixin {
  static bool _nudgeShown = false; // once per app start
  bool _nudge = false;
  Timer? _nudgeTimer;

  final _columnKeys = {
    for (final status in kTaskStatusLabels.keys) status: GlobalKey(),
  };
  late final _recognizer = DelayedMultiDragGestureRecognizer(delay: kDragPress)
    ..onStart = _startDrag;
  late final _return = AnimationController(vsync: this, duration: kCardReturn);

  /// The finger that may drag; others are ignored until it is lifted.
  int? _pointer;

  /// The card under that finger, before and during a drag.
  ({TaskCard task, BuildContext context})? _pressed;
  TaskCard? _dragged;
  Map<String, bool> _targets = const {};
  String? _over;
  double _cardHeight = 0;
  OverlayEntry? _overlay;
  EdgeDraggingAutoScroller? _scroller;

  /// Moves the columns sideways; null while they are below each other.
  EdgeDraggingAutoScroller? _sideScroller;
  Offset _finger = Offset.zero;
  Offset _grab = Offset.zero; // the finger's place on the card

  /// Where the card was when the drag began, from the corner of the page's content.
  Offset _home = Offset.zero;
  final _cardAt = ValueNotifier(Offset.zero);

  /// The card that was just dropped: it settles once the board shows it in its new column.
  ({String id, String to})? _landed;
  Timer? _landedTimer;

  @override
  void initState() {
    super.initState();
    _updateMotions();
  }

  @override
  void didUpdateWidget(TaskColumns old) {
    super.didUpdateWidget(old);
    _updateMotions();
  }

  void _updateMotions() {
    if (!_nudgeShown && (widget.tasks ?? const []).isNotEmpty) {
      _nudgeShown = _nudge = true;
      // Cards that are built later, when they scroll into view, must not wiggle
      _nudgeTimer = Timer(
        kCardNudgeDelay + kCardNudge,
        () => setState(() => _nudge = false),
      );
    }
    if (_isLanded) {
      _landedTimer ??= Timer(kLandedFor, () {
        setState(() => _landed = null);
        _landedTimer = null;
      });
    }
  }

  bool get _isLanded =>
      _landed != null &&
      (widget.tasks ?? const []).any(
        (task) => task.id == _landed!.id && task.status == _landed!.to,
      );

  @override
  void dispose() {
    _nudgeTimer?.cancel();
    _landedTimer?.cancel();
    _stopScrolling();
    _recognizer.dispose();
    _return.dispose();
    _removeOverlay();
    _cardAt.dispose();
    super.dispose();
  }

  // Dragging

  void _released(PointerEvent event) {
    if (event.pointer == _pointer) _pointer = null;
  }

  Drag? _startDrag(Offset finger) {
    final (:task, :context) = _pressed!;
    if (_dragged != null || !context.mounted) return null;
    final box = context.findRenderObject()! as RenderBox;
    final corner = box.localToGlobal(Offset.zero);
    final size = box.size;
    HapticFeedback.selectionClick();

    _finger = finger;
    _grab = finger - corner;
    _cardAt.value = corner;
    final side = Scrollable.maybeOf(context, axis: Axis.horizontal);
    _scroller = _autoScroller(Scrollable.of(context, axis: Axis.vertical));
    _sideScroller = side == null ? null : _autoScroller(side);
    _home = corner + _scrolled;
    _overlay = OverlayEntry(
      builder: (_) => ValueListenableBuilder(
        valueListenable: _cardAt,
        builder: (_, corner, child) => Positioned(
          left: corner.dx,
          top: corner.dy,
          width: size.width,
          height: size.height,
          child: child!,
        ),
        child: IgnorePointer(
          child: ExcludeSemantics(
            child: LiftedCard(child: TaskCardView(task: task)),
          ),
        ),
      ),
    );
    Overlay.of(context, rootOverlay: true).insert(_overlay!);
    setState(() {
      _dragged = task;
      _cardHeight = size.height;
      _targets = widget.movesOf(task);
    });
    return _CardDrag(
      onMove: (finger) {
        _finger = finger;
        _cardAt.value = finger - _grab;
        _followFinger();
      },
      onDrop: () => _endDrag(_over),
      onCancel: () => _endDrag(null),
    );
  }

  EdgeDraggingAutoScroller _autoScroller(ScrollableState scrollable) =>
      EdgeDraggingAutoScroller(
        scrollable,
        velocityScalar: kDragScrollSpeed,
        onScrollViewScrolled: _followFinger,
      );

  void _stopScrolling() {
    _scroller?.stopAutoScroll();
    _sideScroller?.stopAutoScroll();
  }

  Offset get _scrolled => Offset(
    _sideScroller?.scrollable.position.pixels ?? 0,
    _scroller!.scrollable.position.pixels,
  );

  /// Finds the column under the finger, and scrolls when the finger is near an edge.
  void _followFinger() {
    if (_targets.isEmpty || !mounted) return;
    final column = _columnAt(_finger);
    final over = _targets.containsKey(column) ? column : null;
    if (over != _over) setState(() => _over = over);
    _scroller!.startAutoScrollIfNecessary(
      Rect.fromLTRB(
        _finger.dx,
        // The page runs on under the header
        _finger.dy - kDragScrollEdge - MediaQuery.paddingOf(context).top,
        _finger.dx + 1,
        _finger.dy + kDragScrollEdge,
      ),
    );
    _sideScroller?.startAutoScrollIfNecessary(
      Rect.fromLTRB(
        _finger.dx - kDragScrollEdge,
        _finger.dy,
        _finger.dx + kDragScrollEdge,
        _finger.dy + 1,
      ),
    );
  }

  String? _columnAt(Offset point) {
    for (final MapEntry(key: status, value: key) in _columnKeys.entries) {
      final column = key.currentContext?.findRenderObject();
      if (column is! RenderSliver || column.geometry == null) continue;
      final area = MatrixUtils.transformRect(
        column.getTransformTo(null),
        Offset.zero &
            Size(
              column.constraints.crossAxisExtent,
              column.geometry!.paintExtent,
            ),
      );
      // Side by side the space below a short column belongs to it too
      final bottom = _sideBySide ? double.infinity : area.bottom;
      if (Rect.fromLTRB(
        area.left,
        area.top,
        area.right,
        bottom,
      ).contains(point)) {
        return status;
      }
    }
    return null;
  }

  Future<void> _endDrag(String? to) async {
    final task = _dragged!;
    final back = _targets[to];
    _stopScrolling();
    setState(() {
      _targets = const {};
      _over = null;
    });
    if (to == null || back == null) return _slideBack();

    _finishDrag();
    if (await widget.onDrop(task, to, back: back) && mounted) {
      setState(() => _landed = (id: task.id, to: to));
      _updateMotions(); // the board may show it already
    }
  }

  Future<void> _slideBack() async {
    if (!MediaQuery.disableAnimationsOf(context)) {
      final card = _pressed!.context;
      // Scrolled far away the card is not built, but its place is known
      final home = card.mounted
          ? (card.findRenderObject()! as RenderBox).localToGlobal(Offset.zero)
          : _home - _scrolled;
      final path = _return
          .drive(CurveTween(curve: Curves.ease))
          .drive(Tween(begin: _cardAt.value, end: home));
      void move() => _cardAt.value = path.value;
      _return.addListener(move);
      await _return.forward(from: 0).orCancel.catchError((_) {});
      if (!mounted) return;
      _return.removeListener(move);
    }
    _finishDrag();
  }

  void _finishDrag() {
    _removeOverlay();
    setState(() => _dragged = null);
  }

  void _removeOverlay() {
    _overlay?.remove();
    _overlay?.dispose();
    _overlay = null;
  }

  // Building

  bool get _sideBySide =>
      MediaQuery.sizeOf(context).width >= kColumnsInRowWidth;

  @override
  Widget build(BuildContext context) {
    if (_sideBySide) return SliverToBoxAdapter(child: _row());
    return SliverMainAxisGroup(
      slivers: [
        for (final status in kTaskStatusLabels.keys)
          SliverPadding(
            padding: const EdgeInsets.only(bottom: kColumnGap),
            sliver: _column(status),
          ),
      ],
    );
  }

  /// The columns side by side, scrolling sideways when they do not fit.
  // shortcut: builds every card at once, make it lazy when a board has hundreds of tasks
  Widget _row() {
    final count = kTaskStatusLabels.length;
    final minWidth = count * kColumnMinWidth + (count - 1) * kColumnGap;
    return LayoutBuilder(
      builder: (_, box) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: max(box.maxWidth, minWidth),
          child: ShrinkWrappingViewport(
            offset: ViewportOffset.zero(),
            slivers: [
              SliverCrossAxisGroup(
                slivers: [
                  for (final status in kTaskStatusLabels.keys) ...[
                    if (status != kTaskStatusLabels.keys.first)
                      const SliverConstrainedCrossAxis(
                        maxExtent: kColumnGap,
                        sliver: SliverToBoxAdapter(),
                      ),
                    _column(status),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _column(String status) {
    final c = context.colors;
    final isTarget = _targets.containsKey(status);
    final isOver = _over == status;
    final cards = widget.tasks?.where((t) => t.status == status).toList();
    final landedHere = _isLanded && _landed!.to == status;
    // The gap opens where the board's order will put the card
    final gapAt = isOver && cards != null
        ? cards.where((card) => landsBefore(card, _dragged!)).length
        : null;

    return DecoratedSliver(
      key: _columnKeys[status],
      decoration: BoxDecoration(
        color: isOver
            ? c.primary.withValues(alpha: 0.1)
            : c.muted.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(kRadiusXl),
        border: isTarget
            ? Border.all(
                width: 2,
                color: isOver ? c.primary : c.primary.withValues(alpha: 0.3),
              )
            : null,
      ),
      sliver: SliverPadding(
        padding: const EdgeInsets.all(8),
        sliver: SliverMainAxisGroup(
          slivers: [
            SliverToBoxAdapter(
              child: _ColumnHeader(
                status: status,
                count: cards?.length,
                pops: landedHere,
              ),
            ),
            if (cards == null)
              const SliverToBoxAdapter(child: Skeleton(height: 112))
            else if (cards.isEmpty && gapAt == null)
              SliverToBoxAdapter(child: _EmptyColumn(widget.emptyText))
            else
              SliverList.separated(
                itemCount: cards.length + (gapAt == null ? 0 : 1),
                // A card that moves in the list stays the same widget, also during a drag
                findItemIndexCallback: (key) {
                  final i = cards.indexWhere((t) => ValueKey(t.id) == key);
                  if (i < 0) return null;
                  return gapAt != null && i >= gapAt ? i + 1 : i;
                },
                separatorBuilder: (_, _) => const SizedBox(height: kCardGap),
                itemBuilder: (_, i) {
                  if (i == gapAt) return _gap();
                  final task = cards[gapAt != null && i > gapAt ? i - 1 : i];
                  return KeyedSubtree(
                    key: ValueKey(task.id),
                    child: _card(task, landedHere && task.id == _landed!.id),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _gap() => DashedBox(
    height: _cardHeight,
    color: context.colors.primary.withValues(alpha: 0.6),
    fill: context.colors.primary.withValues(alpha: 0.05),
  );

  Widget _card(TaskCard task, bool hasLanded) {
    final Widget card = PlayMotion(
      hasLanded
          ? Motion.settle
          : _nudge
          ? Motion.nudge
          : null,
      child: TaskCardView(task: task, onTap: () => widget.onOpen(task)),
    );
    if (widget.movesOf(task).isEmpty) return card;

    final isDragged = task.id == _dragged?.id;
    return Builder(
      builder: (context) => Listener(
        onPointerDown: (event) {
          if (_pointer != null || _dragged != null) return;
          _pointer = event.pointer;
          _pressed = (task: task, context: context);
          _recognizer.addPointer(event);
        },
        onPointerUp: _released,
        onPointerCancel: _released,
        child: Stack(
          children: [
            Visibility.maintain(visible: !isDragged, child: card),
            if (isDragged)
              Positioned.fill(
                child: DashedBox(
                  color: this.context.colors.mutedForeground.withValues(
                    alpha: 0.3,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Hands the finger's moves to the board.
class _CardDrag extends Drag {
  final void Function(Offset finger) onMove;
  final VoidCallback onDrop;
  final VoidCallback onCancel;

  _CardDrag({
    required this.onMove,
    required this.onDrop,
    required this.onCancel,
  });

  @override
  void update(DragUpdateDetails details) => onMove(details.globalPosition);

  @override
  void end(DragEndDetails details) => onDrop();

  @override
  void cancel() => onCancel();
}

class _ColumnHeader extends StatelessWidget {
  final String status;
  final int? count;
  final bool pops;

  const _ColumnHeader({
    required this.status,
    required this.count,
    required this.pops,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    label: '${kTaskStatusLabels[status]}: ${count ?? 0}',
    excludeSemantics: true,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: StatusBadge(
                kTaskStatusLabels[status]!,
                tone: kTaskStatusTones[status]!,
              ),
            ),
          ),
          PlayMotion(
            pops ? Motion.pop : null,
            child: Text(
              '${count ?? '–'}',
              style: kTextSm.semibold.tabular.colored(
                context.colors.mutedForeground,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _EmptyColumn extends StatelessWidget {
  final String text;

  const _EmptyColumn(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 16),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: kTextXs.colored(context.colors.mutedForeground),
    ),
  );
}
