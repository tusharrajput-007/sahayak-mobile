import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_card.dart';
import 'package:sahayak_mobile/components/app_tabs.dart';
import 'package:sahayak_mobile/components/export_button.dart';
import 'package:sahayak_mobile/components/layout/app_page.dart';
import 'package:sahayak_mobile/components/skeleton.dart';
import 'package:sahayak_mobile/components/states.dart';
import 'package:sahayak_mobile/models/incident.dart';
import 'package:sahayak_mobile/models/meeting.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/screens/meetings/meeting_form_sheet.dart';
import 'package:sahayak_mobile/screens/meetings/meeting_picker.dart';
import 'package:sahayak_mobile/screens/meetings/meeting_room_view.dart';
import 'package:sahayak_mobile/screens/meetings/meetings_constants.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/console.dart';
import 'package:sahayak_mobile/services/live_query.dart';
import 'package:sahayak_mobile/services/session.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// A meeting chooser at the top, the chosen meeting below it.
class MeetingsScreen extends StatefulWidget {
  /// The meeting to open; null opens the first one.
  final String? meetingId;

  const MeetingsScreen({super.key, this.meetingId});

  @override
  State<MeetingsScreen> createState() => _MeetingsScreenState();
}

class _MeetingsScreenState extends State<MeetingsScreen> {
  Incident? _incident;
  bool _showAll = false;
  LiveQuery<List<MeetingListItem>>? _board;
  LiveQuery<MeetingRoom>? _room;

  @override
  void initState() {
    super.initState();
    _openRoom();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final console = context.watch<Console>();
    // Until then the chosen operation center is not known
    if (console.isLoading) return;
    final changed = _incident?.id != console.incident?.id;
    _incident = console.incident;
    if (_board == null || changed && !_showAll) _openBoard();
  }

  @override
  void didUpdateWidget(MeetingsScreen old) {
    super.didUpdateWidget(old);
    if (widget.meetingId == old.meetingId) return;
    _openRoom();
    // "Meetings" was tapped in the menu while a meeting was open
    WidgetsBinding.instance.addPostFrameCallback((_) => _openFirst());
  }

  @override
  void dispose() {
    _board?.dispose();
    _room?.dispose();
    super.dispose();
  }

  void _openBoard() {
    final incidentId = _showAll ? null : _incident?.id;
    _board?.dispose();
    _board = LiveQuery(() async {
      final board = await api.get(
        '/meetings/board',
        query: {'incidentId': incidentId},
      );
      return [for (final row in board['rows']) MeetingListItem.fromJson(row)];
    }, interval: () => kMeetingPoll)..addListener(_openFirst);
  }

  void _openRoom() {
    final id = widget.meetingId;
    _room?.dispose();
    _room = id == null
        ? null
        : LiveQuery(
            () async =>
                MeetingRoom.fromJson(await api.get('/meetings/$id/room')),
            interval: () => _room?.data?.meeting.isLive ?? false
                ? kLiveMeetingPoll
                : kMeetingPoll,
          );
  }

  /// Without a chosen meeting: a live one, else the next scheduled, else the latest past.
  void _openFirst() {
    final first = _board?.data?.firstOrNull;
    if (mounted && widget.meetingId == null && first != null) _open(first.id);
  }

  void _open(String id) => context.go('$kMeetingsPath/$id');

  Future<void> _create({required bool startNow}) async {
    final id = await openMeetingForm(
      context,
      incident: _incident,
      startNow: startNow,
    );
    if (id == null || !mounted) return;
    _board?.refresh();
    _open(id);
  }

  void _setScope(int tab) => setState(() {
    _showAll = tab == 1;
    _openBoard();
  });

  @override
  Widget build(BuildContext context) {
    final canCreate = context.watch<Session>().can('meetings:create');
    return AppPage(
      children: [
        PageHeader(
          title: 'Meetings',
          description:
              'Emergency calls with a live transcript; the AI drafts the '
              'minutes and the editor approves them.',
          actions: [
            const ExportButton(path: '/meetings'),
            if (canCreate) ...[
              AppButton(
                'Schedule',
                icon: LucideIcons.plus,
                kind: ButtonKind.outline,
                onPressed: () => _create(startNow: false),
              ),
              AppButton(
                'New emergency meeting',
                icon: LucideIcons.siren,
                onPressed: () => _create(startNow: true),
              ),
            ],
          ],
        ),
        if (_incident != null) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: AppTabs(
              labels: [_incident!.code, 'All meetings'],
              selected: _showAll ? 1 : 0,
              textStyle: kTextXs,
              onChanged: _setScope,
            ),
          ),
          const SizedBox(height: 8),
        ],
        ListenableBuilder(
          listenable: Listenable.merge([_board, _room]),
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [?_chooser(), ?_content()],
          ),
        ),
      ],
    );
  }

  Widget? _chooser() {
    final board = _board;
    if (board == null || board.isLoading) return const Skeleton(height: 40);
    if (board.error != null) return ErrorState(onRetry: board.reload);
    final open = _room?.data?.meeting;
    if (board.data!.isEmpty && open == null) return null;
    return MeetingPicker(
      meetings: board.data!,
      selectedId: widget.meetingId,
      selectedTitle: open?.title,
      onChanged: _open,
    );
  }

  Widget? _content() {
    final room = _room;
    if (room == null) {
      final hasNone = _board?.error == null && (_board?.data?.isEmpty ?? false);
      if (!hasNone) return null;
      return const AppCard(
        padding: EdgeInsets.all(24),
        child: EmptyState(
          icon: LucideIcons.calendarClock,
          title: 'No meetings yet',
          description: 'Start an emergency meeting or schedule one.',
        ),
      );
    }
    if (room.error != null) {
      return AppCard(
        padding: const EdgeInsets.all(24),
        child: Text(
          errorDetail(room.error!),
          style: kTextSm.colored(context.colors.destructive),
        ),
      );
    }
    if (room.isLoading) {
      return const Column(
        spacing: 16,
        children: [Skeleton(height: 384), Skeleton(height: 384)],
      );
    }
    return MeetingRoomView(
      key: ValueKey(widget.meetingId),
      query: room,
      onChanged: () => _board?.refresh(),
    );
  }
}
