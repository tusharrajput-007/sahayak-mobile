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
class SearchableSelect extends StatelessWidget {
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

  Future<void> _open(BuildContext context) async {
    final picked = await showOptionPicker(
      context,
      options: options,
      selected: value,
      searchHint: searchHint,
      emptyText: emptyText,
      maxLength: maxLength,
      typed: allowCustom ? _customOption : null,
    );
    if (picked != null) onChanged(picked.value);
  }

  Option? _customOption(String text) {
    final isKnown = options.any(
      (o) => o.label.toLowerCase() == text.toLowerCase(),
    );
    return isKnown ? null : Option(text, 'Use “$text”');
  }

  @override
  Widget build(BuildContext context) {
    final known = options.where((o) => o.value == value).firstOrNull?.label;
    return PickerBox(
      text: known ?? (allowCustom ? value : null),
      placeholder: placeholder,
      trailingIcon: LucideIcons.chevronsUpDown,
      onTap: enabled ? () => _open(context) : null,
      onClear: clearable ? () => onChanged(null) : null,
    );
  }
}
