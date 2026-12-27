import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/models/war_room.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/screens/war_room/panel_widgets.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_constants.dart';
import 'package:sahayak_mobile/screens/war_room/war_room_links.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/format.dart';

const _noReports = 'No reports yet';
const _sinceOpened = 'since it opened';

final _indian = NumberFormat('#,##,##0.##', 'en_IN');

/// "1,62,400", or "—" when nothing was reported (never a made-up 0).
String figureText(num? value) =>
    value == null ? kNoValue : _indian.format(value);

/// Up to 10 small boxes; those the user may not see are left out.
class KeyNumbers extends StatelessWidget {
  final WarRoomNumbers numbers;

  const KeyNumbers(this.numbers, {super.key});

  @override
  Widget build(BuildContext context) {
    final boxes = _boxes();
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = switch (constraints.maxWidth) {
          >= 544 => 5,
          >= 448 => 3,
          _ => 2,
        };
        return EqualRows(columns: columns, children: boxes);
      },
    );
  }

  List<Widget> _boxes() {
    final n = numbers;
    final help = n.help;
    final impact = n.impact;
    final isDistrict = n.districtId != null;
    return [
      _NumberBox(
        icon: LucideIcons.shieldCheck,
        label: 'Tasks open',
        value: '${n.tasksOpen}',
        note: 'of ${n.tasksTotal} total',
        href: kTasksPath,
      ),
      _NumberBox(
        icon: LucideIcons.alarmClock,
        label: 'Past deadline',
        value: '${n.tasksOverdue}',
        note: 'of ${n.tasksOpen} open',
        isDanger: n.tasksOverdue > 0,
        href: kTasksPath,
      ),
      _NumberBox(
        icon: LucideIcons.bellRing,
        label: 'Escalated',
        value: '${n.tasksEscalated}',
        note: 'open tasks sent up the chain',
        isDanger: n.tasksEscalated > 0,
        href: kTasksPath,
      ),
      if (help != null)
        _NumberBox(
          icon: LucideIcons.lifeBuoy,
          label: 'Help requests open',
          value: '${help.open}',
          note: '${help.critical} critical',
          isDanger: help.critical > 0,
          href: kHelpRequestsPath,
        ),
      if (isDistrict)
        _figure(
          LucideIcons.mapPin,
          'Villages affected',
          n.areasAffected,
          'approved SitReps',
          href: null,
        )
      else
        _NumberBox(
          icon: LucideIcons.mapPin,
          label: 'Districts affected',
          value: figureText(n.areasAffected),
          note: 'on the map',
        ),
      if (impact != null) ...[
        _figure(
          LucideIcons.users,
          'Population affected',
          impact.populationAffected,
          'now, approved SitReps',
        ),
        _figure(
          LucideIcons.tent,
          'In relief camps',
          impact.peopleInCamps,
          '${figureText(impact.reliefCamps)} camps',
        ),
        _figure(
          LucideIcons.heartCrack,
          'Lives lost',
          impact.livesLost,
          _sinceOpened,
        ),
        _figure(
          LucideIcons.userSearch,
          'Missing',
          impact.missing,
          _sinceOpened,
        ),
        _figure(
          LucideIcons.house,
          'Houses damaged',
          impact.housesDamaged,
          _sinceOpened,
        ),
      ],
    ];
  }

  /// A number of the situation reports.
  Widget _figure(
    IconData icon,
    String label,
    num? value,
    String note, {
    String? href = kReportsPath,
  }) => _NumberBox(
    icon: icon,
    label: label,
    value: figureText(value),
    note: value == null ? _noReports : note,
    href: href,
  );
}

class _NumberBox extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String note;
  final bool isDanger;
  final String? href;

  const _NumberBox({
    required this.icon,
    required this.label,
    required this.value,
    required this.note,
    this.isDanger = false,
    this.href,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final href = this.href;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(kRadiusLg),
        boxShadow: kShadowCard,
      ),
      child: Material(
        color: c.card,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: c.border),
          borderRadius: BorderRadius.circular(kRadiusLg),
        ),
        child: InkWell(
          onTap: href == null ? null : () => openHref(context, href),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Icon(icon, size: 12, color: c.mutedForeground),
                    ),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: kText2xs.medium
                            .copyWith(height: 1.25)
                            .colored(c.mutedForeground),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: kTextBase.semibold.tabular.copyWith(
                    height: 1.25,
                    color: isDanger ? c.destructive : null,
                  ),
                ),
                Text(
                  note,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: kText3xs.colored(c.mutedForeground),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
