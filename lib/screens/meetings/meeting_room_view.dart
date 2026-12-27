import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_card.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/models/meeting.dart';
import 'package:sahayak_mobile/screens/meetings/call_link_box.dart';
import 'package:sahayak_mobile/screens/meetings/live_transcript.dart';
import 'package:sahayak_mobile/screens/meetings/meeting_status_badge.dart';
import 'package:sahayak_mobile/screens/meetings/meeting_timer.dart';
import 'package:sahayak_mobile/screens/meetings/minutes_card.dart';
import 'package:sahayak_mobile/screens/meetings/note_taker_box.dart';
import 'package:sahayak_mobile/screens/meetings/people_sheet.dart';
import 'package:sahayak_mobile/screens/meetings/room_actions.dart';
import 'package:sahayak_mobile/services/live_query.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/format.dart';

/// The open meeting: the call with its transcript, then its minutes. [query] must have data.
class MeetingRoomView extends StatelessWidget {
  final LiveQuery<MeetingRoom> query;

  /// Called after a change that the meeting chooser shows too.
  final VoidCallback onChanged;

  const MeetingRoomView({
    super.key,
    required this.query,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final room = query.data!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              _RoomHeader(
                room: room,
                onPeople: () => showPeopleSheet(context, query, onChanged),
              ),
              if (!room.meeting.isOver)
                RoomActions(query: query, onChanged: onChanged),
              NoteTakerBox(room),
              if (room.can('pasteLink'))
                CallLinkBox(query: query, onChanged: onChanged),
              LiveTranscript(room),
            ],
          ),
        ),
        MinutesCard(query),
      ],
    );
  }
}

class _RoomHeader extends StatelessWidget {
  final MeetingRoom room;
  final VoidCallback onPeople;

  const _RoomHeader({required this.room, required this.onPeople});

  @override
  Widget build(BuildContext context) {
    final meeting = room.meeting;
    final time = meeting.isLive
        ? 'Started ${formatTime(meeting.startedAt ?? meeting.startAt)} IST'
        : '${formatRange(meeting.startAt, meeting.endAt)} IST';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                meeting.title,
                style: kTextLg.semibold.copyWith(height: 1.375),
              ),
            ),
            MutedText(room.subtitle, style: kTextXs),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (meeting.isLive && meeting.startedAt != null)
              MeetingTimer(meeting.startedAt!),
            MeetingStatusBadge(meeting.status),
            AppButton(
              'People',
              icon: LucideIcons.users,
              kind: ButtonKind.outline,
              size: ButtonSize.small,
              trailing: _CountPill(room.invitees.length),
              onPressed: onPeople,
            ),
          ],
        ),
        MutedText(
          '$time · ${meeting.joined} of ${meeting.attendees} joined',
          style: kTextXs.tabular,
        ),
      ],
    );
  }
}

class _CountPill extends StatelessWidget {
  final int count;

  const _CountPill(this.count);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6),
    decoration: ShapeDecoration(
      color: context.colors.muted,
      shape: const StadiumBorder(),
    ),
    child: Text(
      '$count',
      semanticsLabel: '$count invited',
      style: kTextXs.tabular,
    ),
  );
}
