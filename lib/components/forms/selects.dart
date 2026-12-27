import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_menu.dart';
import 'package:sahayak_mobile/components/forms/option_picker.dart';
import 'package:sahayak_mobile/components/forms/picker_box.dart';
import 'package:sahayak_mobile/models/option.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// A select for short lists: the choices open as a menu under the box.
/// For a filter, make the first option `Option('', 'All states')`.
class AppSelect extends StatelessWidget {
  final List<Option> options;
  final String? value;
  final ValueChanged<String> onChanged;
  final String placeholder;
  final bool enabled;
  final double height;
  final TextStyle textStyle;

  const AppSelect({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.placeholder = 'Select…',
    this.enabled = true,
    this.height = kControlHeight,
    this.textStyle = kTextSm,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => AppMenu(
      width: constraints.maxWidth,
      items: [
        for (final option in options)
          AppMenuItem(
            option.label,
            description: option.description,
            selected: option.value == value,
            onPressed: () => onChanged(option.value),
          ),
      ],
      builder: (context, toggle) => PickerBox(
        text: options.where((o) => o.value == value).firstOrNull?.label,
        placeholder: placeholder,
        trailingIcon: LucideIcons.chevronDown,
        height: height,
        textStyle: textStyle,
        onTap: enabled ? toggle : null,
      ),
    ),
  );
}

/// A select with search, for long lists.
class SearchableSelect extends StatefulWidget {
  final List<Option> options;
  final String? value;

  /// Called with null when the value is cleared.
  final ValueChanged<String?> onChanged;
  final String placeholder;
  final String searchHint;
  final String emptyText;
  final bool clearable;
  final bool enabled;

  /// The options are only suggestions: any typed text can be used as the value.
  final bool allowCustom;
  final int? maxLength;

  const SearchableSelect({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.placeholder = 'Select…',
    this.searchHint = 'Search…',
    this.emptyText = 'No matches.',
    this.clearable = false,
    this.enabled = true,
    this.allowCustom = false,
    this.maxLength,
  });

  @override
  State<SearchableSelect> createState() => _SearchableSelectState();
}

class _SearchableSelectState extends State<SearchableSelect> {
  /// For the open list: its choices may still be loading.
  late final _options = ValueNotifier(widget.options);

  @override
  void didUpdateWidget(SearchableSelect old) {
    super.didUpdateWidget(old);
    // Not now: the open list is outside this widget and cannot be rebuilt during a build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _options.value = widget.options;
    });
  }

  @override
  void dispose() {
    _options.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    final picked = await showOptionPicker(
      context,
      options: _options,
      selected: widget.value,
      searchHint: widget.searchHint,
      emptyText: widget.emptyText,
      maxLength: widget.maxLength,
      typed: widget.allowCustom ? _customOption : null,
    );
    if (picked != null && mounted) widget.onChanged(picked.value);
  }

  Option? _customOption(String text) {
    final isKnown = widget.options.any(
      (o) => o.label.toLowerCase() == text.toLowerCase(),
    );
    return isKnown ? null : Option(text, 'Use “$text”');
  }

  @override
  Widget build(BuildContext context) {
    final known = widget.options
        .where((o) => o.value == widget.value)
        .firstOrNull
        ?.label;
    return PickerBox(
      text: known ?? (widget.allowCustom ? widget.value : null),
      placeholder: widget.placeholder,
      trailingIcon: LucideIcons.chevronsUpDown,
      onTap: widget.enabled ? _open : null,
      onClear: widget.clearable ? () => widget.onChanged(null) : null,
    );
  }
}
