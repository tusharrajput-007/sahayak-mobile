import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/badges.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/components/user_avatar.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';
import 'package:sahayak_mobile/utils/format.dart';

/// Where a column goes on the card of a record.
enum ColumnPlace { title, subtitle, field }

/// One value of a record: a column of the website's table, here a line on a card.
class ListColumn {
  /// The server's name for sorting.
  final String id;
  final String label;
  final Widget Function(MasterRecord record) cell;
  final ColumnPlace place;
  final bool sortable;

  const ListColumn(
    this.id,
    this.label,
    this.cell, {
    this.place = ColumnPlace.field,
    this.sortable = true,
  });
}

ListColumn textColumn(
  String id,
  String label,
  String? Function(MasterRecord record) text, {
  ColumnPlace place = ColumnPlace.field,
  bool sortable = true,
}) => ListColumn(
  id,
  label,
  (r) => Text(text(r) ?? kNoValue),
  place: place,
  sortable: sortable,
);

/// A number, or a code made of digits.
ListColumn numberColumn(String id, String label, {bool sortable = true}) =>
    ListColumn(
      id,
      label,
      (r) => Text('${r[id] ?? kNoValue}', style: kTextSm.tabular),
      sortable: sortable,
    );

/// A short code such as "DMJ", in the website's typewriter font.
ListColumn codeColumn(String id) => ListColumn(
  id,
  'Code',
  (r) => Text(
    r[id] ?? kNoValue,
    // The line stays as high as the others
    style: kTextXs.copyWith(fontFamily: 'monospace', height: 20 / 12),
  ),
);

final statusColumn = ListColumn(
  'isActive',
  'Status',
  (r) => StatusBadge.active(r['isActive']),
);

/// A name, or a grey dash.
ListColumn nameColumn(
  String id,
  String label,
  String? Function(MasterRecord record) name, {
  bool sortable = true,
}) => ListColumn(id, label, (r) {
  final text = name(r);
  return text == null ? const MutedText(kNoValue) : Text(text);
}, sortable: sortable);

/// The card title of a person: avatar and name.
ListColumn personColumn(String Function(MasterRecord record) name) =>
    ListColumn(
      'name',
      'Name',
      (r) => Row(
        spacing: 10,
        children: [
          UserAvatar(name(r), size: 28),
          Expanded(child: Text(name(r))),
        ],
      ),
      place: ColumnPlace.title,
    );
