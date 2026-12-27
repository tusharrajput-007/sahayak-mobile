import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_card.dart';
import 'package:sahayak_mobile/components/app_dialog.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/models/meeting.dart';
import 'package:sahayak_mobile/models/suggestion.dart';
import 'package:sahayak_mobile/screens/meetings/editor_dialog.dart';
import 'package:sahayak_mobile/screens/meetings/meetings_constants.dart';
import 'package:sahayak_mobile/screens/meetings/minutes_item.dart';
import 'package:sahayak_mobile/screens/meetings/pending_note.dart';
import 'package:sahayak_mobile/screens/meetings/reject_dialog.dart';
import 'package:sahayak_mobile/screens/meetings/room_writes.dart';
import 'package:sahayak_mobile/screens/meetings/suggestion_dialog.dart';
import 'package:sahayak_mobile/screens/meetings/suggestion_queue.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/live_query.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/format.dart';

/// The minutes of the open meeting: suggestions for its editor, then what was approved.
class MinutesCard extends StatefulWidget {
  final LiveQuery<MeetingRoom> query;

  const MinutesCard(this.query, {super.key});

  @override
  State<MinutesCard> createState() => _MinutesCardState();
}

class _MinutesCardState extends State<MinutesCard> {
  bool _isDeciding = false;

  LiveQuery<MeetingRoom> get _query => widget.query;
  MeetingRoom get _room => _query.data!;

  /// A decision made with one tap, without a dialog.
  Future<void> _decide(String path, Object body, String done) async {
    setState(() => _isDeciding = true);
    try {
      await _query.show(api.post('/meeting-suggestions/$path', body));
      showToast(done);
    } catch (e) {
      showToast(errorDetail(e), kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => _isDeciding = false);
    }
  }

  void _approve(Suggestion item) => _decide(
    '${item.id}/approve',
    suggestionBody(
      text: item.text,
      ownerId: item.owner?.id,
      dueAt: item.dueAt,
      districtId: item.district?.id,
    ),
    'Approved. It is in the minutes.',
  );

  Future<void> _convert(Suggestion item) async {
    dynamic result;
    final converted = await showConfirm(
      context,
      title: 'Convert to task?',
      description:
          '“${item.text}” becomes a task for '
          '${item.owner?.name ?? 'its owner'} (source: Meeting). The owner is '
          'told at once and the reminder ladder starts.',
      confirmLabel: 'Convert to task',
      onConfirm: () async =>
          result = await api.post('/meeting-suggestions/${item.id}/convert'),
    );
    if (!converted) return;
    showToast(result['message']);
    if (mounted) _query.refresh();
  }

  Future<void> _share() async {
    final last = _room.sharedAt;
    dynamic result;
    final shared = await showConfirm(
      context,
      title: 'Share the minutes?',
      description: [
        'Every attendee with an email address gets the approved decisions and '
            'action items.',
        if (last != null) 'They were last shared on ${formatDateTime(last)}.',
      ].join(' '),
      confirmLabel: 'Share minutes',
      onConfirm: () async =>
          result = await api.post('/meetings/${_room.meeting.id}/send-mom'),
    );
    if (!shared) return;
    final count = result['notified'];
    showToast('Minutes emailed to $count ${count == 1 ? 'person' : 'people'}.');
    if (mounted) _query.refresh();
  }

  /// The editor's view of a change said later in the meeting.
  Widget? _pendingNote(Suggestion item) {
    if (!_room.can('review') || item.pendingChange == null) return null;
    void settle(String action, String done) =>
        _decide('${item.id}/pending', {'action': action}, done);
    return PendingNote(
      item,
      busy: _isDeciding,
      onApply: () => editMinutesItem(context, _query, item, applyChange: true),
      onRemove: () => settle('remove', 'Removed from the minutes.'),
      onReject: () => rejectSuggestion(
        context,
        _query,
        item,
        reason: 'Called off later in the meeting.',
      ),
      onKeep: () => settle('dismiss', 'Kept as it is.'),
    );
  }

  Widget _section(String title, List<Suggestion> items) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      Semantics(header: true, child: Text(title, style: kTextSm.semibold)),
      if (items.isEmpty)
        const MutedText('None approved yet.', style: kTextXs)
      else
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            for (final item in items)
              MinutesItem(
                item,
                key: ValueKey(item.id),
                onEdit: _room.can('review')
                    ? () => editMinutesItem(context, _query, item)
                    : null,
                // Not offered when this user can never make a task of it
                onConvert: item.isAction && _room.convertReason == null
                    ? () => _convert(item)
                    : null,
                pendingNote: _pendingNote(item),
              ),
          ],
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final room = _room;
    final hasMinutes = room.decisions.isNotEmpty || room.actions.isNotEmpty;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Header(_query),
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                if (room.suggestions.isNotEmpty)
                  SuggestionQueue(
                    room: room,
                    busy: _isDeciding,
                    onApprove: _approve,
                    onEdit: (item) => approveWithEdits(context, _query, item),
                    onReject: (item) => rejectSuggestion(context, _query, item),
                    pendingNote: _pendingNote,
                  ),
                _section('Decisions', room.decisions),
                _section('Action items', room.actions),
                if (room.rejectedCount > 0)
                  MutedText(
                    '${room.rejectedCount} suggestion'
                    '${room.rejectedCount == 1 ? '' : 's'} rejected.',
                    style: kTextXs,
                  ),
                if (room.can('share') || room.sharedAt != null)
                  _ShareRow(
                    room,
                    onShare: room.can('share') ? _share : null,
                    enabled: hasMinutes,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final LiveQuery<MeetingRoom> query;

  const _Header(this.query);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final room = query.data!;
    final waiting = room.suggestions.length;
    final decisions = room.decisions.length;
    final actions = room.actions.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 8,
        runSpacing: 8,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text('Minutes', style: kTextBase.semibold),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 4,
                children: [
                  Icon(
                    LucideIcons.sparkles,
                    size: 12,
                    color: c.mutedForeground,
                  ),
                  Flexible(
                    child: MutedText(
                      '${kDrafterLabels[room.drafter] ?? 'Minutes'} · '
                      'editor ${room.editor?.name ?? 'not chosen'}',
                      style: kTextXs,
                    ),
                  ),
                ],
              ),
              Text.rich(
                TextSpan(
                  style: kTextXs.tabular.colored(c.mutedForeground),
                  children: [
                    if (waiting > 0)
                      TextSpan(
                        text: '$waiting waiting · ',
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: c.primary,
                        ),
                      ),
                    TextSpan(
                      text:
                          '$decisions decision${decisions == 1 ? '' : 's'} · '
                          '$actions action item${actions == 1 ? '' : 's'}',
                    ),
                  ],
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              if (room.can('addPoint'))
                AppButton(
                  'Add point',
                  icon: LucideIcons.plus,
                  kind: ButtonKind.outline,
                  size: ButtonSize.small,
                  onPressed: () => addMinutesPoint(context, query),
                ),
              if (room.can('changeEditor'))
                AppButton(
                  'Change editor',
                  icon: LucideIcons.userPen,
                  kind: ButtonKind.ghost,
                  size: ButtonSize.small,
                  onPressed: () => changeEditor(context, query),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ShareRow extends StatelessWidget {
  final MeetingRoom room;

  /// Null when this user may not share.
  final VoidCallback? onShare;
  final bool enabled;

  const _ShareRow(this.room, {required this.onShare, required this.enabled});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (onShare != null) ...[
        const Divider(),
        const SizedBox(height: 12),
        AppButton(
          'Share minutes',
          icon: LucideIcons.mail,
          kind: ButtonKind.outline,
          size: ButtonSize.small,
          onPressed: enabled ? onShare : null,
        ),
        const SizedBox(height: 8),
      ],
      if (room.sharedAt != null)
        MutedText(
          'Last shared ${formatDateTime(room.sharedAt)}.',
          style: kTextXs,
        ),
    ],
  );
}
