import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/skeleton.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/models/war_room.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/screens/war_room/reminders.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// A small dot that pulses beside something live.
class LiveDot extends StatelessWidget {
  final Color color;

  const LiveDot({super.key, required this.color});

  @override
  Widget build(BuildContext context) => Pulse(
    child: Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    ),
  );
}

/// "Emergency call live: 3 of 4 joined · Send reminder"
class EmergencyCallLine extends StatefulWidget {
  final EmergencyCall call;
  final String incidentId;
  final bool canRecall;
  final VoidCallback onChanged;

  const EmergencyCallLine({
    super.key,
    required this.call,
    required this.incidentId,
    required this.canRecall,
    required this.onChanged,
  });

  @override
  State<EmergencyCallLine> createState() => _EmergencyCallLineState();
}

class _EmergencyCallLineState extends State<EmergencyCallLine> {
  bool _isBusy = false;

  Future<void> _remind() async {
    setState(() => _isBusy = true);
    try {
      await remindNotJoined(widget.incidentId);
      if (mounted) widget.onChanged();
    } catch (e) {
      showToast(errorDetail(e), kind: ToastKind.error);
    }
    if (mounted) setState(() => _isBusy = false);
  }

  @override
  Widget build(BuildContext context) {
    final call = widget.call;
    return Wrap(
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        LiveDot(color: context.colors.destructive),
        const Text('Emergency call live:', style: kTextSm),
        Semantics(
          link: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => context.go('$kMeetingsPath/${call.meetingId}'),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                '${call.joined} of ${call.notified} joined',
                style: kTextSm.medium.tabular,
              ),
            ),
          ),
        ),
        if (widget.canRecall && call.joined < call.notified) ...[
          Text('·', style: kTextSm.colored(context.colors.mutedForeground)),
          AppButton(
            'Send reminder',
            icon: LucideIcons.messageSquare,
            kind: ButtonKind.outline,
            size: ButtonSize.tiny,
            padded: true,
            busy: _isBusy,
            onPressed: _remind,
          ),
        ],
      ],
    );
  }
}
