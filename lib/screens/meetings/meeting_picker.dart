import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_menu.dart';
import 'package:sahayak_mobile/models/meeting.dart';
import 'package:sahayak_mobile/screens/meetings/meeting_status_badge.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/format.dart';

/// Time and attendance of a meeting, by its status.
String meetingLine(MeetingListItem m) {
  final day = formatDate(m.startAt);
  final time = formatTime(m.startAt);
  final start = m.startedAt ?? m.startAt;
  return switch (m.status) {
    'LIVE' =>
      'live, started ${formatTime(start)} · '
          '${m.joined} of ${m.attendees} joined',
    'SCHEDULED' => '$day, $time · ${m.attendees} invited',
    'CANCELLED' => '$day · cancelled',
    'NOT_HELD' => '$day, $time · not held',
    _ =>
      '${formatDate(start)} · '
          '${formatDuration(start, m.endedAt ?? m.endAt)} · '
          '${m.attendees} attendees',
  };
}

const _groups = {
  'LIVE': 'Live now',
  'SCHEDULED': 'Scheduled',
  'PAST': 'Past meetings',
};

String _groupOf(MeetingListItem m) =>
    _groups.containsKey(m.status) ? m.status : 'PAST';

/// The dropdown that chooses the open meeting: live, then scheduled, then past.
class MeetingPicker extends StatelessWidget {
  /// In the server's order.
  final List<MeetingListItem> meetings;

  /// The open meeting; it can be one that is not in [meetings], e.g. from a link.
  final String? selectedId;
  final String? selectedTitle;
  final ValueChanged<String> onChanged;

  const MeetingPicker({
    super.key,
    required this.meetings,
    required this.selectedId,
    required this.selectedTitle,
    required this.onChanged,
  });

  static const _height = 40.0;

  @override
  Widget build(BuildContext context) {
    final selected = meetings.where((m) => m.id == selectedId).firstOrNull;
    return LayoutBuilder(
      builder: (context, constraints) => AppMenu(
        width: constraints.maxWidth,
        items: [
          if (selected == null && selectedTitle != null)
            AppMenuItem(
              selectedTitle!,
              bold: true,
              selected: true,
              onPressed: () {},
            ),
          for (final MapEntry(:key, :value) in _groups.entries)
            ..._group(value, meetings.where((m) => _groupOf(m) == key)),
        ],
        builder: (context, toggle) => _trigger(context, selected, toggle),
      ),
    );
  }

  List<Widget> _group(String label, Iterable<MeetingListItem> meetings) => [
    if (meetings.isNotEmpty) _GroupLabel(label),
    for (final meeting in meetings)
      AppMenuItem(
        meeting.title,
        selected: meeting.id == selectedId,
        onPressed: () => onChanged(meeting.id),
        child: _MeetingRow(meeting),
      ),
  ];

  Widget _trigger(
    BuildContext context,
    MeetingListItem? selected,
    VoidCallback toggle,
  ) {
    final c = context.colors;
    final title = selected?.title ?? selectedTitle;
    return Semantics(
      button: true,
      label: 'Meeting',
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(kRadiusMd),
          boxShadow: kShadowSm,
        ),
        child: Material(
          color: c.background,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: c.input),
            borderRadius: BorderRadius.circular(kRadiusMd),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: toggle,
            child: Container(
              constraints: const BoxConstraints(minHeight: _height),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                spacing: 4,
                children: [
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        text: title ?? 'Choose a meeting',
                        style: title == null
                            ? kTextSm.colored(c.mutedForeground)
                            : kTextSm.medium,
                        children: [
                          if (selected != null)
                            TextSpan(
                              text: ' · ${meetingLine(selected)}',
                              style: kTextXs.tabular
                                  .copyWith(fontWeight: FontWeight.w400)
                                  .colored(c.mutedForeground),
                            ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (selected != null) MeetingStatusBadge(selected.status),
                  Icon(
                    LucideIcons.chevronDown,
                    color: c.foreground.withValues(alpha: 0.5),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  final String label;

  const _GroupLabel(this.label);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    child: Text(
      label.toUpperCase(),
      semanticsLabel: label,
      style: kTextXs.semibold
          .copyWith(letterSpacing: 0.3)
          .colored(context.colors.mutedForeground),
    ),
  );
}

/// Two lines, where the website has one: a phone would cut off the time.
class _MeetingRow extends StatelessWidget {
  final MeetingListItem meeting;

  const _MeetingRow(this.meeting);

  @override
  Widget build(BuildContext context) => Row(
    spacing: 12,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              meeting.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: kTextSm.medium,
            ),
            Text(
              meetingLine(meeting),
              style: kTextXs.tabular.colored(context.colors.mutedForeground),
            ),
          ],
        ),
      ),
      MeetingStatusBadge(meeting.status),
    ],
  );
}
