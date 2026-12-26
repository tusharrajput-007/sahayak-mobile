import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/format.dart';

/// One month, weeks from Monday. Days are 'yyyy-MM-dd' text, which also sorts by date.
class Calendar extends StatefulWidget {
  final String selected;
  final String? min;
  final String? max;
  final ValueChanged<String> onPicked;

  const Calendar({
    super.key,
    required this.selected,
    this.min,
    this.max,
    required this.onPicked,
  });

  @override
  State<Calendar> createState() => _CalendarState();
}

class _CalendarState extends State<Calendar> {
  static const _weekdays = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
  static const _cell = 40.0;

  final String _today = todayIst();
  late DateTime _month = _firstMonth();

  DateTime _firstMonth() {
    var day = widget.selected.isEmpty ? _today : widget.selected;
    if (_isBefore(day, widget.min)) day = widget.min!;
    if (_isAfter(day, widget.max)) day = widget.max!;
    final date = DateTime.parse(day);
    return DateTime(date.year, date.month);
  }

  bool _isBefore(String day, String? min) =>
      min != null && min.isNotEmpty && day.compareTo(min) < 0;

  bool _isAfter(String day, String? max) =>
      max != null && max.isNotEmpty && day.compareTo(max) > 0;

  void _move(int months) =>
      setState(() => _month = DateTime(_month.year, _month.month + months));

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.mutedForeground;
    // Every week that has a day of this month
    final firstCell = 1 - (_month.weekday - 1);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final weeks = ((daysInMonth - firstCell + 1) / 7).ceil();

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: _cell * 7,
            child: Row(
              children: [
                AppIconButton(
                  LucideIcons.chevronLeft,
                  label: 'Go to previous month',
                  kind: ButtonKind.outline,
                  size: 28,
                  onPressed: () => _move(-1),
                ),
                Expanded(
                  child: Text(
                    DateFormat('MMMM yyyy').format(_month),
                    textAlign: TextAlign.center,
                    style: kTextSm.medium,
                  ),
                ),
                AppIconButton(
                  LucideIcons.chevronRight,
                  label: 'Go to next month',
                  kind: ButtonKind.outline,
                  size: 28,
                  onPressed: () => _move(1),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final day in _weekdays)
                SizedBox(
                  width: _cell,
                  height: 24,
                  child: Text(
                    day,
                    textAlign: TextAlign.center,
                    textScaler: TextScaler.noScaling,
                    style: kTextHelp.colored(muted),
                  ),
                ),
            ],
          ),
          for (var week = 0; week < weeks; week++)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 7; i++)
                  _dayCell(
                    DateTime(
                      _month.year,
                      _month.month,
                      firstCell + week * 7 + i,
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _dayCell(DateTime date) {
    final c = context.colors;
    final day = isoDay(date);
    final isOff = _isBefore(day, widget.min) || _isAfter(day, widget.max);
    final isSelected = day == widget.selected;
    final isOutside = date.month != _month.month;

    var color = c.foreground;
    if (isOutside || isOff) color = c.mutedForeground;
    if (isSelected) color = c.primaryForeground;
    if (isOff) color = color.withValues(alpha: 0.5);

    return Semantics(
      button: true,
      selected: isSelected,
      label: formatDay(day),
      excludeSemantics: true,
      child: InkWell(
        onTap: isOff ? null : () => widget.onPicked(day),
        borderRadius: BorderRadius.circular(kRadiusMd),
        child: Container(
          width: _cell - 4,
          height: _cell - 4,
          margin: const EdgeInsets.all(2),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? c.primary : (day == _today ? c.muted : null),
            borderRadius: BorderRadius.circular(kRadiusMd),
          ),
          child: Text(
            '${date.day}',
            textScaler: TextScaler.noScaling, // the cells do not grow
            style: kTextSm.colored(color),
          ),
        ),
      ),
    );
  }
}
