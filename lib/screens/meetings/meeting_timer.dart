import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/screens/meetings/meeting_rules.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// How long the meeting has been running, "00:42:07".
class MeetingTimer extends StatefulWidget {
  final DateTime startedAt;

  const MeetingTimer(this.startedAt, {super.key});

  @override
  State<MeetingTimer> createState() => _MeetingTimerState();
}

class _MeetingTimerState extends State<MeetingTimer> {
  late final Timer _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Time running',
    child: Text(
      meetingTimer(widget.startedAt, DateTime.now()),
      style: kTextLg.semibold
          .colored(context.colors.destructive)
          .copyWith(
            fontFamily: 'monospace',
            fontFamilyFallback: const ['Menlo'], // iOS
          ),
    ),
  );
}
