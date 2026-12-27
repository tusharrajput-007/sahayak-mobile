import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/forms/picker_box.dart';
import 'package:sahayak_mobile/components/forms/searchable_list.dart';
import 'package:sahayak_mobile/components/forms/toggles.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/models/option.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/screens/masters/widgets/text_badge.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// A select for several values: the chosen ones are badges in the box, the choices open from
/// the bottom of the screen with a search.
class MultiSelect extends StatelessWidget {
  final List<Option> options;
  final List<String> values;
  final ValueChanged<List<String>> onChanged;
  final String placeholder;
  final String searchHint;
  final bool enabled;

  /// Chosen values shown before "+N more".
  final int maxBadges;

  const MultiSelect({
    super.key,
    required this.options,
    required this.values,
    required this.onChanged,
    required this.placeholder,
    this.searchHint = 'Search…',
    this.enabled = true,
    this.maxBadges = kMaxBadges,
  });

  void _open(BuildContext context) => showListSheet<void>(
    context,
    (_) => _MultiPicker(
      options: options,
      values: values,
      onChanged: onChanged,
      searchHint: searchHint,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final chosen = options.where((o) => values.contains(o.value)).toList();
    return PickerBox(
      text: null,
      placeholder: placeholder,
      trailingIcon: LucideIcons.chevronsUpDown,
      onTap: enabled ? () => _open(context) : null,
      child: chosen.isEmpty
          ? null
          : Padding(
              padding: const EdgeInsets.fromLTRB(0, 6, 8, 6),
              child: Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final option in chosen.take(maxBadges))
                    RemovableBadge(
                      option.label,
                      onRemove: () => onChanged([
                        ...values.where((v) => v != option.value),
                      ]),
                    ),
                  if (chosen.length > maxBadges)
                    TextBadge('+${chosen.length - maxBadges} more'),
                ],
              ),
            ),
    );
  }
}

class _MultiPicker extends StatefulWidget {
  final List<Option> options;
  final List<String> values;
  final ValueChanged<List<String>> onChanged;
  final String searchHint;

  const _MultiPicker({
    required this.options,
    required this.values,
    required this.onChanged,
    required this.searchHint,
  });

  @override
  State<_MultiPicker> createState() => _MultiPickerState();
}

class _MultiPickerState extends State<_MultiPicker> {
  late List<String> _values = widget.values;

  void _set(List<String> values) {
    setState(() => _values = values);
    widget.onChanged(values);
  }

  void _toggle(String value) => _set(
    _values.contains(value)
        ? [..._values.where((v) => v != value)]
        : [..._values, value],
  );

  @override
  Widget build(BuildContext context) => SearchableList(
    searchHint: widget.searchHint,
    search: (text) => searchOptions(widget.options, text),
    rowBuilder: _row,
    footer: _values.isEmpty ? const SizedBox() : _buildCount(),
  );

  Widget _buildCount() => Column(
    children: [
      const Divider(),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            Expanded(
              child: MutedText(
                '${_values.length} selected',
                style: kTextXs.tabular,
              ),
            ),
            AppButton(
              'Clear',
              kind: ButtonKind.ghost,
              size: ButtonSize.small,
              onPressed: () => _set(const []),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _row(Option option) {
    final isChosen = _values.contains(option.value);
    return Semantics(
      checked: isChosen,
      child: InkWell(
        onTap: () => _toggle(option.value),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            spacing: 8,
            children: [
              CheckMark(isChosen),
              Expanded(child: Text(option.label, style: kTextSm)),
            ],
          ),
        ),
      ),
    );
  }
}
