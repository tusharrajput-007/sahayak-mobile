import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_menu.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/screens/masters/widgets/list_column.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// A record of a list: title, subtitle, the other columns below each other, and the row menu.
class RecordCard extends StatelessWidget {
  final MasterRecord record;
  final List<ListColumn> columns;

  /// Read by screen readers on the menu button.
  final String name;

  /// Items of the row menu; without any there is no menu.
  final List<Widget> actions;
  final void Function(MasterRecord record)? onTap;

  const RecordCard({
    super.key,
    required this.record,
    required this.columns,
    required this.name,
    required this.actions,
    this.onTap,
  });

  Iterable<ListColumn> _at(ColumnPlace place) =>
      columns.where((c) => c.place == place);

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      InkWell(
        onTap: onTap == null ? null : () => onTap!(record),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                constraints: const BoxConstraints(minHeight: 28),
                padding: EdgeInsets.only(right: actions.isEmpty ? 0 : 36),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final column in _at(ColumnPlace.title))
                      DefaultTextStyle.merge(
                        style: kTextBase.medium,
                        child: column.cell(record),
                      ),
                    for (final column in _at(ColumnPlace.subtitle))
                      DefaultTextStyle.merge(
                        style: kTextSm.colored(context.colors.mutedForeground),
                        child: column.cell(record),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              _fields(),
            ],
          ),
        ),
      ),
      if (actions.isNotEmpty)
        Positioned(
          top: 4,
          right: 0,
          child: AppMenu(
            width: kRowMenuWidth,
            alignEnd: true,
            items: actions,
            builder: (_, toggle) => AppIconButton(
              LucideIcons.ellipsis,
              label: 'Actions for $name',
              size: 32,
              onPressed: toggle,
            ),
          ),
        ),
    ],
  );

  Widget _fields() {
    final fields = _at(ColumnPlace.field).toList();
    return Table(
      // The label stays beside its value when that is higher, e.g. a button
      defaultVerticalAlignment: TableCellVerticalAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      columnWidths: const {
        // Large text must leave room for the values
        0: MinColumnWidth(IntrinsicColumnWidth(), FractionColumnWidth(0.5)),
      },
      children: [
        for (final (index, column) in fields.indexed)
          TableRow(
            children: [
              Padding(
                padding: EdgeInsets.only(top: index == 0 ? 0 : 4, right: 12),
                child: MutedText(column.label),
              ),
              Container(
                padding: EdgeInsets.only(top: index == 0 ? 0 : 4),
                alignment: Alignment.topLeft, // else a badge gets full width
                child: column.cell(record),
              ),
            ],
          ),
      ],
    );
  }
}
