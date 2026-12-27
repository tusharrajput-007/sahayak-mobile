import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_dialog.dart';
import 'package:sahayak_mobile/components/forms/calendar.dart';
import 'package:sahayak_mobile/components/forms/option_picker.dart';
import 'package:sahayak_mobile/components/forms/picker_box.dart';
import 'package:sahayak_mobile/models/option.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/format.dart';
import 'package:sahayak_mobile/utils/time_of_day.dart';

/// An India calendar day as 'yyyy-MM-dd'; '' = empty. Days outside [min] to [max] are off.
class DateInput extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  final String? min;
  final String? max;
  final bool clearable;
  final bool enabled;

  const DateInput({
    super.key,
    required this.value,
    required this.onChanged,
    this.min,
    this.max,
    this.clearable = false,
    this.enabled = true,
  });

  Future<void> _open(BuildContext context) async {
    // Else the last text field gets the focus back, and the page scrolls to it
    FocusManager.instance.primaryFocus?.unfocus();
    final day = await showAppDialog<String>(
      context,
      (context) => Center(
        child: Material(
          color: context.colors.card,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: context.colors.border),
            borderRadius: BorderRadius.circular(kRadiusMd),
          ),
          child: Calendar(
            selected: value,
            min: min,
            max: max,
            onPicked: (day) => Navigator.pop(context, day),
          ),
        ),
      ),
    );
    if (day != null) onChanged(day);
  }

  @override
  Widget build(BuildContext context) => PickerBox(
    text: value.isEmpty ? null : formatDay(value),
    placeholder: 'dd-mmm-yyyy',
    leadingIcon: LucideIcons.calendarDays,
    onTap: enabled ? () => _open(context) : null,
    onClear: clearable ? () => onChanged('') : null,
  );
}

/// A time of day as 'HH:mm'; '' = empty. The list has steps of 15 minutes and any typed
/// time is accepted.
///
/// For an end time pass [start] and [dayOffset] (days between the two dates): only later
/// times are listed, each with its duration.
class TimeInput extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  final String? start;
  final int dayOffset;
  final bool clearable;
  final bool enabled;

  const TimeInput({
    super.key,
    required this.value,
    required this.onChanged,
    this.start,
    this.dayOffset = 0,
    this.clearable = false,
    this.enabled = true,
  });

  Future<void> _open(BuildContext context) async {
    final times = {...kTimeOptions, if (value.isNotEmpty) value}.toList()
      ..sort();
    final picked = await showOptionPicker(
      context,
      options: ValueNotifier(endTimeOptions(times, start, dayOffset)),
      selected: value,
      scrollTo: start == null
          ? '${istParts(DateTime.now()).time.substring(0, 2)}:00'
          : null,
      searchHint: 'hh:mm AM/PM',
      emptyText: 'No later time on this day.',
      typed: (text) {
        final time = parseTime(text);
        return time == null ? null : Option(time, formatTimeOfDay(time));
      },
    );
    if (picked != null) onChanged(picked.value);
  }

  @override
  Widget build(BuildContext context) => PickerBox(
    text: value.isEmpty ? null : formatTimeOfDay(value),
    placeholder: 'hh:mm AM/PM',
    leadingIcon: LucideIcons.clock,
    onTap: enabled ? () => _open(context) : null,
    onClear: clearable ? () => onChanged('') : null,
  );
}

/// The [times] after [start] with their duration ("11:00 AM · 1 hr"), or all without a start.
List<Option> endTimeOptions(List<String> times, String? start, int dayOffset) {
  final from = start == null ? null : toMinutes(start);
  if (from == null) {
    return [for (final time in times) Option(time, formatTimeOfDay(time))];
  }
  final options = <Option>[];
  for (final time in times) {
    final minutes = toMinutes(time)! + dayOffset * 24 * 60 - from;
    if (minutes <= 0) continue;
    final duration = formatDurationShort(minutes);
    options.add(Option(time, '${formatTimeOfDay(time)} · $duration'));
  }
  return options;
}
