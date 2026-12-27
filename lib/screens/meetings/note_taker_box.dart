import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/badges.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/models/meeting.dart';
import 'package:sahayak_mobile/screens/meetings/meetings_constants.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// Where the note-taker is, and what went wrong with it, the call or the AI.
class NoteTakerBox extends StatelessWidget {
  final MeetingRoom room;

  const NoteTakerBox(this.room, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final meeting = room.meeting;
    final source = room.transcriptSource;
    final isRealNoteTaker = source != null && source != kSimulator;
    final help = isRealNoteTaker && room.botError == null
        ? kBotStatusHelp[room.botStatus]
        : null;
    final hasNothingYet =
        meeting.isLive &&
        room.transcript.isEmpty &&
        !kBotActiveStatuses.contains(room.botStatus) &&
        room.botError == null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: c.muted.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(kRadiusLg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Icon(LucideIcons.radio, color: c.mutedForeground),
              StatusBadge(
                kBotStatusLabels[room.botStatus] ?? room.botStatus,
                tone: switch (room.botStatus) {
                  'JOINING' || 'WAITING' => Tone.warning,
                  'IN_CALL' => Tone.success,
                  'FAILED' => Tone.danger,
                  _ => Tone.neutral,
                },
              ),
              if (source != null)
                MutedText(
                  kTranscriptSourceLabels[source] ?? source,
                  style: kTextXs,
                ),
            ],
          ),
          if (help != null)
            Text(
              help,
              style: room.botStatus == 'WAITING'
                  ? kTextSm.medium.colored(c.warningSoftForeground)
                  : kTextXs.colored(c.mutedForeground),
            ),
          if (room.botError != null) _Problem(room.botError!, c.destructive),
          if (meeting.status == 'COMPLETED' && room.videoSyncError != null)
            _Problem(room.videoSyncError!, c.warningSoftForeground),
          if (room.aiError != null)
            _Problem(room.aiError!, c.warningSoftForeground),
          if (hasNothingYet)
            MutedText(
              [
                room.botAvailable
                    ? 'The note-taker joins Google Meet and Zoom calls.'
                    : 'No note-taker is configured.',
                if (room.can('simulate'))
                  'Use “Start simulated meeting” to see the live transcript '
                      'and AI minutes with a scripted flood call.',
              ].join(' '),
              style: kTextXs,
            ),
          if (meeting.status == 'NOT_HELD')
            const MutedText(
              'This meeting was not held: nobody started it before its end '
              'time. It can no longer be changed.',
              style: kTextXs,
            ),
          if (meeting.isScheduled &&
              room.botAvailable &&
              !room.botLinkOk &&
              room.can('edit'))
            const MutedText(
              'No Google Meet or Zoom link yet: add one with Edit, or paste it '
              'after “Start now”. The note-taker joins that call.',
              style: kTextXs,
            ),
        ],
      ),
    );
  }
}

class _Problem extends StatelessWidget {
  final String message;
  final Color color;

  const _Problem(this.message, this.color);

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 6,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Icon(LucideIcons.triangleAlert, size: 14, color: color),
      ),
      Expanded(child: Text(message, style: kTextXs.colored(color))),
    ],
  );
}
