import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/badges.dart';
import 'package:sahayak_mobile/models/task_card.dart';
import 'package:sahayak_mobile/screens/tasks/task_rules.dart';
import 'package:sahayak_mobile/screens/tasks/tasks_constants.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// One task on the board and in the War Room. A tap opens it.
class TaskCardView extends StatelessWidget {
  final TaskCard task;
  final VoidCallback? onTap;

  const TaskCardView({super.key, required this.task, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final overdue = deadlineText(task).overdue;
    final radius = BorderRadius.circular(kRadiusLg);
    final card = Material(
      color: c.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: c.border),
        borderRadius: radius,
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            overdue ? 12 + _stripeWidth : 13,
            13,
            13,
            13,
          ),
          child: _CardBody(task),
        ),
      ),
    );

    return Semantics(
      button: true,
      label: '${task.code} ${task.title}${overdue ? ', past deadline' : ''}',
      onTap: onTap,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(borderRadius: radius, boxShadow: kShadowSm),
        child: CustomPaint(
          foregroundPainter: overdue ? _StripePainter(c.destructive) : null,
          child: card,
        ),
      ),
    );
  }
}

const _stripeWidth = 4.0;

/// A thick left border that thins out into the round corners, as browsers draw it.
class _StripePainter extends CustomPainter {
  final Color color;

  const _StripePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    const inner = Radius.elliptical(kRadiusLg - _stripeWidth, kRadiusLg - 1);
    final outside = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(kRadiusLg),
    );
    final inside = RRect.fromLTRBAndCorners(
      _stripeWidth,
      1,
      size.width,
      size.height - 1,
      topLeft: inner,
      bottomLeft: inner,
    );
    canvas
      ..clipRect(Rect.fromLTWH(0, 0, kRadiusLg - 2, size.height))
      ..drawDRRect(outside, inside, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_StripePainter old) => color != old.color;
}

class _CardBody extends StatelessWidget {
  final TaskCard task;

  const _CardBody(this.task);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final muted = kTextXs.colored(c.mutedForeground);
    final deadline = deadlineText(task);
    final deadlineColor = deadline.overdue ? c.destructive : c.mutedForeground;

    Widget line(String text, TextStyle style, {int lines = 1}) => Text(
      text,
      maxLines: lines,
      overflow: TextOverflow.ellipsis,
      style: style,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        // In a narrow column the badge goes below the code
        Wrap(
          spacing: 8,
          runSpacing: 4,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            line('${task.code} · ${kTaskSourceLabels[task.source]}', muted),
            if (task.escalationCount > 0)
              StatusBadge(
                'Escalated L${task.escalationCount}',
                tone: Tone.danger,
                dot: false,
                horizontalPadding: 8,
              ),
          ],
        ),
        line(task.title, kTextSm.medium.copyWith(height: 1.375), lines: 2),
        line('${task.districtName} · ${task.departmentName}', muted),
        Row(
          spacing: 4,
          children: [
            Icon(
              deadline.overdue ? LucideIcons.alarmClock : LucideIcons.clock,
              size: 14,
              color: deadlineColor,
            ),
            Expanded(
              child: Text(
                deadline.text,
                style: (deadline.overdue ? kTextXs.semibold : kTextXs).colored(
                  deadlineColor,
                ),
              ),
            ),
          ],
        ),
        if (task.status == 'BLOCKED' && task.blockedReason != null)
          line(
            'Blocked: ${task.blockedReason}',
            kTextXs.colored(c.destructive),
            lines: 2,
          ),
        Container(
          padding: const EdgeInsets.only(top: 6),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: c.border)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 8,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    line(task.ownerName, kTextXs.medium),
                    line(
                      joinDots([task.ownerDesignation, task.ownerMobile]),
                      muted,
                    ),
                  ],
                ),
              ),
              if (task.fileCount > 0)
                Row(
                  spacing: 2,
                  children: [
                    Icon(
                      LucideIcons.paperclip,
                      size: 14,
                      color: c.mutedForeground,
                    ),
                    Text('${task.fileCount}', style: muted),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}
