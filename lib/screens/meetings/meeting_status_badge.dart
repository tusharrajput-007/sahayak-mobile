import 'package:flutter/widgets.dart';
import 'package:sahayak_mobile/components/badges.dart';
import 'package:sahayak_mobile/screens/meetings/meetings_constants.dart';

class MeetingStatusBadge extends StatelessWidget {
  final String status;

  const MeetingStatusBadge(this.status, {super.key});

  @override
  Widget build(BuildContext context) => StatusBadge(
    kMeetingStatusLabels[status] ?? status,
    tone: switch (status) {
      'LIVE' => Tone.danger,
      'SCHEDULED' => Tone.info,
      'COMPLETED' => Tone.success,
      _ => Tone.neutral,
    },
  );
}
