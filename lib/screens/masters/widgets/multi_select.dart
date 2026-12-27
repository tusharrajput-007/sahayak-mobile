import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/forms/app_text_input.dart';
import 'package:sahayak_mobile/components/forms/option_picker.dart';
import 'package:sahayak_mobile/components/forms/toggles.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/models/option.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/screens/masters/widgets/text_badge.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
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

  void _open(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.colors.card,
    barrierColor: kOverlayColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(kRadiusXl)),
    ),
    builder: (_) => _MultiPicker(
      options: options,
      values: values,
      onChanged: onChanged,
      searchHint: searchHint,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final chosen = options.where((o) => values.contains(o.value)).toList();
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(kRadiusMd),
          boxShadow: kShadowSm,
        ),
        child: Material(
          color: c.background,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: c.input),
            borderRadius: BorderRadius.circular(kRadiusMd),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? () => _open(context) : null,
            child: Container(
              constraints: const BoxConstraints(minHeight: kControlHeight),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: chosen.isEmpty
                        ? MutedText(placeholder)
                        : Wrap(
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
                  Icon(
                    LucideIcons.chevronsUpDown,
                    color: c.foreground.withValues(alpha: 0.5),
                  ),
                ],
              ),
            ),
          ),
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
  final _search = TextEditingController();
  late List<String> _values = widget.values;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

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
  Widget build(BuildContext context) {
    final shown = searchOptions(widget.options, _search.text);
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
              ),
            ),
            const Divider(),
            Flexible(
              child: shown.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('No matches.', style: kTextSm),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      itemCount: shown.length,
                      itemBuilder: (_, i) => _row(shown[i]),
                    ),
            ),
            if (_values.isNotEmpty) ...[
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
          ],
        ),
      ),
    );
  }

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
