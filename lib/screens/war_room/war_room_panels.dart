import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/scroll_box.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/badges.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/models/incident.dart';
import 'package:sahayak_mobile/models/war_room.dart';
import 'package:sahayak_mobile/screens/war_room/emergency_call_line.dart';
import 'package:sahayak_mobile/screens/war_room/panel_widgets.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_constants.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_links.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/format.dart';

/// The three most urgent help requests; the full queue is on the website.
class HelpRequestsCard extends StatelessWidget {
  final WarRoomHelp help;

  const HelpRequestsCard(this.help, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return PanelCard(
      title: 'Help requests',
      subtitle: Text.rich(
        TextSpan(
          text: '${help.open} open',
          style: kTextXs.colored(c.mutedForeground),
          children: [
            if (help.critical > 0) ...[
              const TextSpan(text: ' · '),
              TextSpan(
                text: '${help.critical} critical',
                style: kTextXs.semibold.colored(c.destructive),
              ),
            ],
          ],
        ),
      ),
      trailing: AppButton(
        'Open queue',
        kind: ButtonKind.outline,
        size: ButtonSize.tiny,
        padded: true,
        onPressed: () => openHref(context, kHelpRequestsPath),
      ),
      child: help.top.isEmpty
          ? const PanelEmptyText(
              'No open help requests for this operation center.',
            )
          : Column(
              spacing: 8,
              children: [for (final item in help.top) _HelpRequestRow(item)],
            ),
    );
  }
}

class _HelpRequestRow extends StatelessWidget {
  final HelpRequest request;

  const _HelpRequestRow(this.request);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (fill, text) = switch (request.tone) {
      'red' => (c.destructive, c.destructiveForeground),
      'orange' => (c.warning, c.warningForeground),
      _ => (c.muted, c.foreground),
    };
    return InkWell(
      onTap: () =>
          openHref(context, '$kHelpRequestsPath?request=${request.id}'),
      borderRadius: BorderRadius.circular(kRadiusMd),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Container(
              constraints: const BoxConstraints(minWidth: 36, minHeight: 28),
              alignment: Alignment.center,
              width: 36,
              decoration: BoxDecoration(
                color: fill,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '${request.score}',
                maxLines: 1,
                style: kTextSm.semibold.tabular.colored(text),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    request.needLine,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: kTextSm.copyWith(height: 1.375),
                  ),
                  Text(
                    '${request.code} · ${request.locationText}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: kTextXs.colored(c.mutedForeground),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LiveFeed extends StatelessWidget {
  final List<FeedEvent> events;

  const LiveFeed(this.events, {super.key});

  @override
  Widget build(BuildContext context) => PanelCard(
    title: 'Live feed',
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        LiveDot(color: context.colors.success),
        Flexible(
          child: Text(
            'updates every ${kWarRoomPoll.inSeconds} s',
            style: kText2xs.colored(context.colors.mutedForeground),
          ),
        ),
      ],
    ),
    child: events.isEmpty
        ? const PanelEmptyText('Nothing has happened yet.')
        : ScrollBox.child(
            maxHeight: kPanelListHeight,
            child: Column(
              spacing: 10,
              children: [for (final event in events) _FeedRow(event)],
            ),
          ),
  );
}

class _FeedRow extends StatelessWidget {
  final FeedEvent event;

  const _FeedRow(this.event);

  @override
  Widget build(BuildContext context) {
    final href = event.href;
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        SizedBox(
          width: MediaQuery.textScalerOf(context).scale(68),
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: MutedText(formatTime(event.at), style: kTextXs.tabular),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              StatusBadge(
                event.source,
                tone: kFeedTones[event.source] ?? Tone.neutral,
                dot: false,
                horizontalPadding: 6,
                fontSize: kText3xs.fontSize!,
              ),
              Text(event.text, style: kTextSm.copyWith(height: 24 / 14)),
            ],
          ),
        ),
      ],
    );
    if (href == null) return row;
    return Semantics(
      link: true,
      child: InkWell(onTap: () => openHref(context, href), child: row),
    );
  }
}

/// Shown when no operation center is open.
class PastIncidents extends StatelessWidget {
  final List<PastIncident> incidents;

  const PastIncidents(this.incidents, {super.key});

  @override
  Widget build(BuildContext context) => PanelCard(
    title: 'Past incidents',
    icon: LucideIcons.calendarClock,
    child: incidents.isEmpty
        ? const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: MutedText('No past incidents.'),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final incident in incidents) ...[
                if (incident != incidents.first) const Divider(),
                _PastIncidentRow(incident),
              ],
            ],
          ),
  );
}

class _PastIncidentRow extends StatelessWidget {
  final PastIncident incident;

  const _PastIncidentRow(this.incident);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      runSpacing: 4,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              incident.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: kTextSm.medium,
            ),
            MutedText(
              '${incident.code ?? 'No code'} · ${incident.disasterName} · '
              'Level ${incident.level} · ${incident.stateName}',
              style: kTextXs,
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            MutedText(formatDate(incident.date), style: kTextXs),
            StatusBadge(
              kIncidentStatusLabels[incident.status] ?? incident.status,
              dot: false,
              horizontalPadding: 8,
            ),
          ],
        ),
      ],
    ),
  );
}
