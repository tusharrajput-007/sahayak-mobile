import 'package:flutter/foundation.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/forms/searchable_list.dart';
import 'package:sahayak_mobile/models/option.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// A list with a search box, from the bottom of the screen. Returns the picked option.
/// The open list follows changes of [options].
///
/// [typed] can offer the search text itself as an option, e.g. a time such as "10:40".
Future<Option?> showOptionPicker(
  BuildContext context, {
  required ValueListenable<List<Option>> options,
  String? selected,

  /// Where the list starts when nothing is selected.
  String? scrollTo,
  String searchHint = 'Search…',
  String emptyText = 'No matches.',
  Option? Function(String text)? typed,
}) {
  return showListSheet(
    context,
    (_) => _OptionPicker(
      options: options,
      selected: selected,
      scrollTo: selected ?? scrollTo,
      searchHint: searchHint,
      emptyText: emptyText,
      typed: typed,
    ),
  );
}

class _OptionPicker extends StatefulWidget {
  final ValueListenable<List<Option>> options;
  final String? selected;
  final String? scrollTo;
  final String searchHint;
  final String emptyText;
  final Option? Function(String text)? typed;

  const _OptionPicker({
    required this.options,
    required this.selected,
    required this.scrollTo,
    required this.searchHint,
    required this.emptyText,
    required this.typed,
  });

  @override
  State<_OptionPicker> createState() => _OptionPickerState();
}

class _OptionPickerState extends State<_OptionPicker> {
  static const _rowPadding = 12.0;

  ScrollController? _scroll;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Rows are one text line high unless they have a description; close enough to start at
    final index = widget.options.value.indexWhere(
      (o) => o.value == widget.scrollTo,
    );
    final rowHeight =
        MediaQuery.textScalerOf(context).scale(20) + 2 * _rowPadding;
    _scroll ??= ScrollController(
      initialScrollOffset: index < 3 ? 0 : (index - 2) * rowHeight,
    );
  }

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  List<Option> _find(String search) {
    final text = search.trim();
    if (text.isEmpty) return widget.options.value;
    final matches = searchOptions(widget.options.value, text);
    final typed = widget.typed?.call(text);
    final isNew = typed != null && !matches.any((o) => o.value == typed.value);
    return [if (isNew) typed, ...matches];
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.options,
    builder: (context, _) => SearchableList(
      searchHint: widget.searchHint,
      emptyText: widget.emptyText,
      search: _find,
      rowBuilder: _row,
      onSubmitted: (option) => Navigator.pop(context, option),
      scroll: _scroll,
    ),
  );

  Widget _row(Option option) {
    final isSelected = option.value == widget.selected;
    final muted = context.colors.mutedForeground;
    return Semantics(
      selected: isSelected,
      child: InkWell(
        onTap: () => Navigator.pop(context, option),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: _rowPadding,
          ),
          child: Row(
            spacing: 8,
            children: [
              Icon(
                LucideIcons.check,
                color: isSelected ? null : Colors.transparent,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(option.label, style: kTextSm),
                    if (option.description?.isNotEmpty ?? false)
                      Text(option.description!, style: kTextXs.colored(muted)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
