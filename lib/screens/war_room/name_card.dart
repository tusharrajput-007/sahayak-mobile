import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_card.dart';
import 'package:sahayak_mobile/components/app_dialog.dart';
import 'package:sahayak_mobile/components/badges.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/models/incident.dart';
import 'package:sahayak_mobile/models/war_room.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/screens/meetings/meeting_form_sheet.dart';
import 'package:sahayak_mobile/screens/war_room/close_dialog.dart';
import 'package:sahayak_mobile/screens/war_room/rename_dialog.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_constants.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/format.dart';

/// The top card: what is going on and the buttons this user may use.
class NameCard extends StatelessWidget {
  final WarRoomIncident incident;
  final WarRoomCan can;

  /// The same operation center from the header, for the level and the meeting form.
  final Incident? current;

  /// After it was renamed or closed.
  final VoidCallback onChanged;

  const NameCard({
    super.key,
    required this.incident,
    required this.can,
    required this.current,
    required this.onChanged,
  });

  Future<void> _startCall(BuildContext context) async {
    final id = await openMeetingForm(
      context,
      incident: current,
      startNow: true,
    );
    if (id != null && context.mounted) context.go('$kMeetingsPath/$id');
  }

  Future<void> _open(BuildContext context, Widget dialog) async {
    final changed = await showAppDialog<bool>(context, (_) => dialog);
    if (changed ?? false) onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final i = incident;
    final width = MediaQuery.sizeOf(context).width;
    final current = this.current;
    final muted = context.colors.mutedForeground;
    final people = [
      if (i.openedByName != null) 'Opened by ${i.openedByName}',
      if (i.approvedByName != null) 'approved by ${i.approvedByName}',
    ].join(' · ');
    final buttons = [
      if (can.createMeeting)
        AppButton(
          'Start emergency call',
          icon: LucideIcons.siren,
          size: ButtonSize.small,
          padded: true,
          onPressed: () => _startCall(context),
        ),
      if (can.close)
        AppButton(
          'Close operation center',
          icon: LucideIcons.lock,
          kind: ButtonKind.outline,
          color: context.colors.destructive,
          size: ButtonSize.small,
          padded: true,
          onPressed: () => _open(
            context,
            CloseDialog(incidentId: i.id, code: i.code, name: i.name),
          ),
        ),
    ];

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                kWarRoomItem.title.toUpperCase(),
                style: kTextXs.medium
                    .copyWith(letterSpacing: 0.3)
                    .colored(muted),
              ),
              if (current != null)
                LevelBadge(level: current.level, status: current.status),
              MutedText(
                [
                  ?i.code,
                  i.disasterName,
                  i.stateName,
                  if (i.openedAt != null) 'Day ${incidentDay(i.openedAt!)}',
                ].join(' · '),
                style: kTextXs,
              ),
            ],
          ),
          // The pen's touch area is higher than the name, so it brings the gap itself
          SizedBox(height: can.rename ? 0 : 8),
          Row(
            children: [
              Flexible(
                child: Semantics(
                  header: true,
                  child: Text(
                    i.name,
                    style: kText2xl.semibold.copyWith(height: 1.25),
                  ),
                ),
              ),
              if (can.rename)
                AppIconButton(
                  LucideIcons.pencil,
                  label: 'Change the incident name',
                  size: kControlHeightSm,
                  color: muted,
                  onPressed: () => _open(
                    context,
                    RenameDialog(incidentId: i.id, name: i.name),
                  ),
                ),
            ],
          ),
          if (i.status == 'CLOSED') _ClosedNote(i),
          if (people.isNotEmpty && !can.rename) const SizedBox(height: 8),
          if (width >= kWideScreen)
            Row(
              spacing: 12,
              children: [
                Expanded(child: MutedText(people, style: kTextXs)),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: width * kButtonsShare),
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    children: buttons,
                  ),
                ),
              ],
            )
          else ...[
            if (people.isNotEmpty) MutedText(people, style: kTextXs),
            if (buttons.isNotEmpty) _ButtonRow(buttons),
          ],
        ],
      ),
    );
  }
}

class _ClosedNote extends StatelessWidget {
  final WarRoomIncident incident;

  const _ClosedNote(this.incident);

  @override
  Widget build(BuildContext context) {
    final i = incident;
    final closed = [
      if (i.closedAt != null) ' on ${formatDateTime(i.closedAt)}',
      if (i.closedByName != null) ' by ${i.closedByName}',
    ].join();
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: context.colors.muted,
        borderRadius: BorderRadius.circular(kRadiusMd),
      ),
      child: Text.rich(
        TextSpan(
          style: kTextSm,
          children: [
            const TextSpan(
              text: 'Closed',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            TextSpan(text: '$closed. Read-only.'),
            if (i.closeReason != null)
              TextSpan(
                text: '\nReason: ${i.closeReason}',
                style: TextStyle(color: context.colors.mutedForeground),
              ),
          ],
        ),
      ),
    );
  }
}

/// Side by side where both fit, else each over the full width.
class _ButtonRow extends StatelessWidget {
  final List<Widget> buttons;

  const _ButtonRow(this.buttons);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => constraints.maxWidth < kButtonsSideBySide
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: buttons,
          )
        : Row(
            spacing: 8,
            children: [for (final button in buttons) Expanded(child: button)],
          ),
  );
}
