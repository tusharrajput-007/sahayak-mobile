import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/scroll_box.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_card.dart';
import 'package:sahayak_mobile/components/badges.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/components/skeleton.dart';
import 'package:sahayak_mobile/models/incident.dart';
import 'package:sahayak_mobile/models/war_room.dart';
import 'package:sahayak_mobile/screens/tasks/task_card_view.dart';
import 'package:sahayak_mobile/screens/tasks/task_sheets.dart';
import 'package:sahayak_mobile/screens/war_room/panel_widgets.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_constants.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_events.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_links.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/live_query.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// The selected district: its open tasks, and "Assign task" filled in with it.
/// Give it a key per operation center and district.
class DistrictPanel extends StatefulWidget {
  final String incidentId;
  final String districtId;

  /// For "New task"; null hides "Assign task".
  final Incident? incident;
  final VoidCallback onClose;
  final VoidCallback onChanged;

  const DistrictPanel({
    super.key,
    required this.incidentId,
    required this.districtId,
    required this.incident,
    required this.onClose,
    required this.onChanged,
  });

  @override
  State<DistrictPanel> createState() => _DistrictPanelState();
}

class _DistrictPanelState extends State<DistrictPanel> {
  late final _query = LiveQuery(
    () async => DistrictDetails.fromJson(
      await api.get(
        '/war-room/districts/${widget.districtId}',
        query: {'incidentId': widget.incidentId},
      ),
    ),
    interval: () => kWarRoomPoll,
    refreshOn: changesWarRoom,
  );

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _refresh() {
    if (!mounted) return;
    _query.refresh();
    widget.onChanged();
  }

  Future<void> _openTask(String id) async {
    await openTask(context, id);
    _refresh();
  }

  Future<void> _assignTask() async {
    final id = await openNewTask(
      context,
      incident: widget.incident!,
      districtId: widget.districtId,
      source: 'WAR_ROOM',
    );
    if (id == null || !mounted) return;
    _refresh();
    await _openTask(id);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _query,
    builder: (context, _) {
      final details = _query.data;
      return AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            _buildHeader(details),
            if (_query.error != null)
              Text(
                errorDetail(_query.error!),
                style: kTextSm.colored(context.colors.destructive),
              )
            else if (details == null)
              const Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  Skeleton(height: 16, widthFactor: 1 / 3),
                  Skeleton(height: 80),
                ],
              )
            else
              ..._buildDetails(details),
          ],
        ),
      );
    },
  );

  Widget _buildHeader(DistrictDetails? details) {
    final district = details?.district;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: MutedText('Selected district', style: kTextXs.medium),
            ),
            if (details != null && details.canAssign && widget.incident != null)
              AppButton(
                'Assign task',
                icon: LucideIcons.clipboardPlus,
                size: ButtonSize.small,
                padded: true,
                onPressed: _assignTask,
              ),
            AppIconButton(
              LucideIcons.x,
              label: 'Close district',
              size: kControlHeightSm,
              onPressed: widget.onClose,
            ),
          ],
        ),
        Row(
          spacing: 6,
          children: [
            Icon(LucideIcons.mapPin, color: context.colors.mutedForeground),
            Flexible(
              child: Text(
                district?.name ?? '…',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: kTextBase.semibold,
              ),
            ),
            if (district != null)
              StatusBadge(
                district.affected ? 'Affected' : 'Not affected',
                tone: district.affected ? Tone.danger : Tone.neutral,
                dot: false,
                horizontalPadding: 8,
              ),
          ],
        ),
      ],
    );
  }

  List<Widget> _buildDetails(DistrictDetails details) {
    final c = context.colors;
    final sitrep = details.sitrep;
    return [
      if (sitrep != null)
        Align(
          alignment: Alignment.centerLeft,
          child: InkWell(
            onTap: () => openHref(context, sitrep.href),
            borderRadius: BorderRadius.circular(kRadiusMd),
            child: Container(
              constraints: const BoxConstraints(minHeight: 40),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                border: Border.all(color: c.border),
                borderRadius: BorderRadius.circular(kRadiusMd),
              ),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusBadge(sitrep.text, tone: sitrep.tone),
                  const MutedText('Open SitRep', style: kTextXs),
                ],
              ),
            ),
          ),
        ),
      Text.rich(
        TextSpan(
          text: 'Open tasks ${details.tasks.length}',
          style: kTextSm.medium,
          children: [
            if (details.overdue > 0)
              TextSpan(
                text: ' · ${details.overdue} past deadline',
                style: TextStyle(color: c.destructive),
              ),
          ],
        ),
      ),
      if (details.tasks.isEmpty)
        const MutedText('No open tasks here.')
      else
        ScrollBox.child(
          maxHeight: kPanelListHeight,
          child: EqualRows(
            columns: MediaQuery.sizeOf(context).width >= kWideScreen ? 2 : 1,
            children: [
              for (final task in details.tasks)
                TaskCardView(task: task, onTap: () => _openTask(task.id)),
            ],
          ),
        ),
    ];
  }
}
