import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_sheet.dart';
import 'package:sahayak_mobile/components/badges.dart';
import 'package:sahayak_mobile/components/forms/selects.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/models/meeting.dart';
import 'package:sahayak_mobile/screens/meetings/meetings_constants.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/live_query.dart';
import 'package:sahayak_mobile/services/lookups.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// Who is invited and who has joined; it follows the open meeting while it is open.
Future<void> showPeopleSheet(
  BuildContext context,
  LiveQuery<MeetingRoom> query,
  VoidCallback onChanged,
) => showAppSheet(
  context,
  (_) => ListenableBuilder(
    listenable: query,
    builder: (context, _) {
      final room = query.data!;
      return AppSheet(
        title: 'People',
        description: room.meeting.title,
        gap: 8,
        children: [
          _InviteeList(room.invitees),
          if (room.can('invite'))
            _AddPerson(query: query, onChanged: onChanged),
        ],
      );
    },
  ),
  wideWidth: kPeopleSheetWidth,
);

class _InviteeList extends StatelessWidget {
  final List<Invitee> invitees;

  const _InviteeList(this.invitees);

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.mutedForeground;
    final joined = invitees.where((i) => i.hasJoined).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text.rich(
          TextSpan(
            text: 'Invited ',
            style: kTextSm.semibold,
            children: [
              TextSpan(
                text: '· $joined of ${invitees.length} joined',
                style: TextStyle(fontWeight: FontWeight.w400, color: muted),
              ),
            ],
          ),
        ),
        if (invitees.isEmpty)
          const MutedText('Nobody is invited.', style: kTextXs)
        else
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: context.colors.border),
              borderRadius: BorderRadius.circular(kRadiusLg),
            ),
            child: Column(
              children: [
                for (final (index, invitee) in invitees.indexed) ...[
                  if (index > 0) const Divider(),
                  _InviteeRow(invitee),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _InviteeRow extends StatelessWidget {
  final Invitee invitee;

  const _InviteeRow(this.invitee);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    child: Row(
      spacing: 8,
      children: [
        Expanded(
          child: Text.rich(
            TextSpan(
              text: invitee.name,
              style: kTextSm,
              children: [
                if (invitee.isGuest)
                  TextSpan(
                    text: ' (guest)',
                    style: kTextXs.colored(context.colors.mutedForeground),
                  ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        StatusBadge(
          invitee.hasJoined ? 'Joined' : 'Not joined',
          tone: invitee.hasJoined ? Tone.success : Tone.neutral,
        ),
      ],
    ),
  );
}

class _AddPerson extends StatefulWidget {
  final LiveQuery<MeetingRoom> query;
  final VoidCallback onChanged;

  const _AddPerson({required this.query, required this.onChanged});

  @override
  State<_AddPerson> createState() => _AddPersonState();
}

class _AddPersonState extends State<_AddPerson> {
  late final _users = LiveQuery(
    () => fetchLookup('users', query: {'stateId': widget.query.data!.stateId}),
  );
  String? _userId;
  bool _saving = false;

  @override
  void dispose() {
    _users.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final id = widget.query.data!.meeting.id;
    setState(() => _saving = true);
    try {
      final result = await api.post('/meetings/$id/invitees', {
        'add': [_userId],
      });
      showToast('Added. They got the invitation.');
      final videoError = result['videoError'];
      if (videoError != null) {
        showToast(
          'The calendar event was not updated: $videoError',
          kind: ToastKind.warning,
        );
      }
      if (!mounted) return;
      _userId = null;
      widget.query.setData(MeetingRoom.fromJson(result['room']));
      widget.onChanged();
    } catch (e) {
      showErrorToast(e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final invited = {for (final i in widget.query.data!.invitees) i.userId};
    return ListenableBuilder(
      listenable: _users,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          SearchableSelect(
            options: [
              for (final option in lookupOptions(_users.data ?? []))
                if (!invited.contains(option.value)) option,
            ],
            value: _userId,
            onChanged: (id) => setState(() => _userId = id),
            placeholder: 'Add a person…',
            searchHint: 'Search people…',
          ),
          AppButton(
            'Add',
            icon: LucideIcons.userPlus,
            busy: _saving,
            onPressed: _userId == null ? null : _add,
          ),
        ],
      ),
    );
  }
}
