import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_dialog.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/models/meeting.dart';
import 'package:sahayak_mobile/screens/meetings/meeting_form_sheet.dart';
import 'package:sahayak_mobile/screens/meetings/meetings_constants.dart';
import 'package:sahayak_mobile/screens/meetings/room_writes.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/live_query.dart';
import 'package:sahayak_mobile/services/session.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/open_link.dart';

/// The buttons of a scheduled or live meeting. The server decides which ones there are.
class RoomActions extends StatefulWidget {
  final LiveQuery<MeetingRoom> query;

  /// Called after a change that the meeting chooser shows too.
  final VoidCallback onChanged;

  const RoomActions({super.key, required this.query, required this.onChanged});

  @override
  State<RoomActions> createState() => _RoomActionsState();
}

class _RoomActionsState extends State<RoomActions> {
  /// The end of the path of the action that runs, e.g. 'simulate'.
  String? _running;
  bool _isReminding = false;

  MeetingRoom get _room => widget.query.data!;
  String get _path => '/meetings/${_room.meeting.id}';

  void _refresh() {
    widget.query.refresh();
    widget.onChanged();
  }

  Future<void> _run(String action, Object body, String done) async {
    setState(() => _running = action);
    try {
      await widget.query.show(api.post('$_path/$action', body));
      showToast(done);
      if (mounted) widget.onChanged();
    } catch (e) {
      showToast(errorDetail(e), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => _running = null);
    }
  }

  Future<void> _remind() async {
    setState(() => _isReminding = true);
    try {
      final count = (await api.post('$_path/remind'))['reminded'];
      showToast(switch (count) {
        0 => 'Everyone has joined. Nobody to remind.',
        1 => "Reminded 1 person who hasn't joined.",
        _ => "Reminded $count people who haven't joined.",
      });
    } catch (e) {
      showToast(errorDetail(e), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => _isReminding = false);
    }
  }

  Future<void> _edit() async {
    final saved = await openMeetingForm(context, meetingId: _room.meeting.id);
    if (saved != null && mounted) _refresh();
  }

  Future<void> _cancel() async {
    final cancelled = await showConfirm(
      context,
      title: 'Cancel "${_room.meeting.title}"?',
      description:
          'Everyone invited is told that the meeting is cancelled. '
          'A cancelled meeting cannot be edited.',
      confirmLabel: 'Cancel meeting',
      cancelLabel: 'Keep meeting',
      destructive: true,
      onConfirm: () => api.post('$_path/cancel'),
    );
    if (!cancelled) return;
    showToast('Meeting cancelled. Everyone invited was told.');
    if (mounted) _refresh();
  }

  Future<void> _end() async {
    final ended = await showConfirm(
      context,
      title: 'End "${_room.meeting.title}"?',
      description:
          'The meeting is marked completed and the note-taker leaves the call. '
          'The editor can still finish the minutes, and items can still become '
          'tasks.',
      confirmLabel: 'End meeting',
      destructive: true,
      // The buttons are gone as soon as the ended meeting is shown, so all is done in here
      onConfirm: () async {
        await widget.query.show(api.post('$_path/end', const {}));
        widget.onChanged();
      },
    );
    if (ended) showToast('Meeting ended.');
  }

  @override
  Widget build(BuildContext context) {
    final room = _room;
    final isIdle = _running == null;

    AppButton action(
      String label,
      IconData icon,
      VoidCallback? onPressed, {
      ButtonKind kind = ButtonKind.outline,
      Color? color,
      bool busy = false,
    }) => AppButton(
      label,
      icon: icon,
      kind: kind,
      size: ButtonSize.small,
      color: color,
      busy: busy,
      onPressed: onPressed,
    );

    AppButton run(
      String name,
      String label,
      IconData icon,
      String done, [
      Object body = const {},
    ]) => action(
      label,
      icon,
      isIdle ? () => _run(name, body, done) : null,
      busy: _running == name,
    );

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _join(),
        if (room.can('start'))
          run(
            'start',
            'Start now',
            LucideIcons.play,
            'Meeting started. Everyone invited was told.',
            const {'simulate': false},
          ),
        if (room.can('simulate'))
          run(
            'simulate',
            'Start simulated meeting',
            LucideIcons.clapperboard,
            'Simulated meeting started. Lines appear every few seconds.',
          ),
        if (room.can('sendBot'))
          run(
            'note-taker',
            room.botStatus == 'NONE'
                ? 'Start note-taker'
                : 'Send the note-taker again',
            LucideIcons.bot,
            kNoteTakerSent,
          ),
        if (room.can('edit')) action('Edit', LucideIcons.pencil, _edit),
        if (room.can('cancel'))
          action(
            'Cancel',
            LucideIcons.ban,
            _cancel,
            color: context.colors.destructive,
          ),
        if (room.can('remind'))
          action(
            "Remind people who haven't joined",
            LucideIcons.bellRing,
            _remind,
            busy: _isReminding,
          ),
        if (room.can('end'))
          action(
            'End meeting',
            LucideIcons.phoneOff,
            isIdle ? _end : null,
            kind: ButtonKind.destructive,
          ),
      ],
    );
  }

  Widget _join() {
    final room = _room;
    final link = room.videoLink;
    final myId = context.watch<Session>().user?.id;
    // The note-taker sees them there: no second call. Join returns when they leave.
    final isInCall =
        room.meeting.isLive &&
        room.botStatus == 'IN_CALL' &&
        room.invitees.any((i) => i.userId == myId && i.isInCall);
    if (isInCall) return const _InCallPill();
    if (link == null) return const MutedText('No video link.', style: kTextXs);
    final provider = kVideoProviders[room.videoProvider];
    return AppButton(
      provider == null ? 'Join' : 'Join (${provider.label})',
      icon: LucideIcons.video,
      size: ButtonSize.small,
      onPressed: () => openLink(link),
    );
  }
}

class _InCallPill extends StatelessWidget {
  const _InCallPill();

  @override
  Widget build(BuildContext context) {
    final color = context.colors.successSoftForeground;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: context.colors.successSoft,
        borderRadius: BorderRadius.circular(kRadiusMd),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Icon(LucideIcons.video, color: color),
          Flexible(
            child: Text(
              "You're in the call",
              style: kTextSm.medium.colored(color),
            ),
          ),
        ],
      ),
    );
  }
}
