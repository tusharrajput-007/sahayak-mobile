import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// The website's switch, 36 x 20. Give it a label with [SwitchRow] where there is room.
class AppSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged; // null = disabled
  final String label;

  const AppSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    toggled: value,
    label: label,
    enabled: onChanged != null,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onChanged == null ? null : () => onChanged!(!value),
      child: SizedBox(
        height: kTapSize,
        child: Center(widthFactor: 1, child: _SwitchTrack(value: value)),
      ),
    ),
  );
}

class _SwitchTrack extends StatelessWidget {
  final bool value;

  const _SwitchTrack({required this.value});

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: kFast,
    width: 36,
    height: 20,
    padding: const EdgeInsets.all(2),
    alignment: value ? Alignment.centerRight : Alignment.centerLeft,
    decoration: BoxDecoration(
      color: value ? context.colors.primary : context.colors.input,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        color: context.colors.background,
        shape: BoxShape.circle,
        boxShadow: kShadowMd,
      ),
    ),
  );
}

/// A bordered row with a label, a help text and a switch; the whole row can be tapped.
class SwitchRow extends StatelessWidget {
  final String label;
  final String? description;
  final bool value;
  final ValueChanged<bool>? onChanged;

  const SwitchRow({
    super.key,
    required this.label,
    this.description,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      toggled: value,
      child: Opacity(
        opacity: onChanged == null ? 0.5 : 1,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onChanged == null ? null : () => onChanged!(!value),
            borderRadius: BorderRadius.circular(kRadiusLg),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(color: context.colors.border),
                borderRadius: BorderRadius.circular(kRadiusLg),
              ),
              child: Row(
                spacing: 16,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(label, style: kTextSm.medium),
                        if (description != null)
                          Text(
                            description!,
                            style: kTextHelp.colored(
                              context.colors.mutedForeground,
                            ),
                          ),
                      ],
                    ),
                  ),
                  _SwitchTrack(value: value),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The 16 px box with a check mark, without its own tap.
class CheckMark extends StatelessWidget {
  final bool value;

  const CheckMark(this.value, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // Not a Container: it would keep the border free and squeeze the icon to 14 px
    return SizedBox.square(
      dimension: 16,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: value ? c.primary : null,
          border: Border.all(color: c.primary),
          borderRadius: BorderRadius.circular(kRadiusSm),
          boxShadow: kShadow,
        ),
        child: value
            ? Icon(LucideIcons.check, size: 16, color: c.primaryForeground)
            : null,
      ),
    );
  }
}

/// A checkbox with its label; the whole row can be tapped.
class CheckboxRow extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  const CheckboxRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      checked: value,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: kTapSize),
          child: Row(
            spacing: 8,
            children: [
              CheckMark(value),
              Expanded(child: Text(label, style: kTextSm)),
            ],
          ),
        ),
      ),
    ),
  );
}
