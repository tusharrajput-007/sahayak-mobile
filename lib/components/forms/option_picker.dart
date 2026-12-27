import 'package:flutter/foundation.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/forms/app_text_input.dart';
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
  int? maxLength,
  Option? Function(String text)? typed,
}) {
  // Else the last text field gets the focus back, and the page scrolls to it
  FocusManager.instance.primaryFocus?.unfocus();
  return showModalBottomSheet<Option>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.colors.card,
    barrierColor: kOverlayColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(kRadiusXl)),
    ),
    builder: (_) => _OptionPicker(
      options: options,
      selected: selected,
      scrollTo: selected ?? scrollTo,
      searchHint: searchHint,
      emptyText: emptyText,
      maxLength: maxLength,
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
  final int? maxLength;
  final Option? Function(String text)? typed;

  const _OptionPicker({
    required this.options,
    required this.selected,
    required this.scrollTo,
    required this.searchHint,
    required this.emptyText,
    required this.maxLength,
    required this.typed,
  });

  @override
  State<_OptionPicker> createState() => _OptionPickerState();
}

class _OptionPickerState extends State<_OptionPicker> {
  static const _rowPadding = 12.0;

  final _search = TextEditingController();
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
    _search.dispose();
    _scroll?.dispose();
    super.dispose();
  }

  List<Option> _shown() {
    final text = _search.text.trim();
    if (text.isEmpty) return widget.options.value;
    final matches = searchOptions(widget.options.value, text);
    final typed = widget.typed?.call(text);
    final isNew = typed != null && !matches.any((o) => o.value == typed.value);
    return [if (isNew) typed, ...matches];
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.options,
    builder: (context, _) => _list(context, _shown()),
  );

  Widget _list(BuildContext context, List<Option> shown) {
    return Padding(
      padding: MediaQuery.viewInsetsOf(context), // stay above the keyboard
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.6,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: AppTextInput(
                controller: _search,
                label: widget.searchHint,
                hint: widget.searchHint,
                icon: LucideIcons.search,
                maxLength: widget.maxLength,
                onChanged: (_) => setState(() {}),
                onSubmitted: () {
                  if (_search.text.trim().isNotEmpty && shown.isNotEmpty) {
                    Navigator.pop(context, shown.first);
                  }
                },
              ),
            ),
            const Divider(),
            Flexible(
              child: shown.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(widget.emptyText, style: kTextSm),
                    )
                  : ListView.builder(
                      controller: _scroll,
                      shrinkWrap: true,
                      padding: const EdgeInsets.only(bottom: 16),
                      itemCount: shown.length,
                      itemBuilder: (context, i) => _row(shown[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }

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

/// Options that contain the text in their label or description.
List<Option> searchOptions(List<Option> options, String text) {
  final query = text.trim().toLowerCase();
  return [
    for (final option in options)
      if ('${option.label} ${option.description ?? ''}'.toLowerCase().contains(
        query,
      ))
        option,
  ];
}
