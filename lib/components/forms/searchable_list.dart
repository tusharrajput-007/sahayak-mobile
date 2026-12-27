import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/forms/app_text_input.dart';
import 'package:sahayak_mobile/models/option.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// Opens a [SearchableList] from the bottom of the screen.
Future<T?> showListSheet<T>(BuildContext context, WidgetBuilder builder) {
  // Else the last text field gets the focus back, and the page scrolls to it
  FocusManager.instance.primaryFocus?.unfocus();
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.colors.card,
    barrierColor: kOverlayColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(kRadiusXl)),
    ),
    builder: builder,
  );
}

/// A search box, the options that match it and an optional [footer].
class SearchableList extends StatefulWidget {
  final String searchHint;
  final String emptyText;

  /// The options to show for the text in the search box.
  final List<Option> Function(String text) search;
  final Widget Function(Option option) rowBuilder;

  /// Gets the first option when the search is submitted.
  final ValueChanged<Option>? onSubmitted;
  final ScrollController? scroll;
  final Widget? footer;

  const SearchableList({
    super.key,
    required this.searchHint,
    this.emptyText = 'No matches.',
    required this.search,
    required this.rowBuilder,
    this.onSubmitted,
    this.scroll,
    this.footer,
  });

  @override
  State<SearchableList> createState() => _SearchableListState();
}

class _SearchableListState extends State<SearchableList> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shown = widget.search(_search.text);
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
                onChanged: (_) => setState(() {}),
                onSubmitted: () {
                  if (_search.text.trim().isNotEmpty && shown.isNotEmpty) {
                    widget.onSubmitted?.call(shown.first);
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
                      controller: widget.scroll,
                      shrinkWrap: true,
                      padding: EdgeInsets.only(
                        bottom: widget.footer == null ? 16 : 0,
                      ),
                      itemCount: shown.length,
                      itemBuilder: (_, i) => widget.rowBuilder(shown[i]),
                    ),
            ),
            ?widget.footer,
          ],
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
