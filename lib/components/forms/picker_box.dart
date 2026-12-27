import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// The closed look of every select, date and time field: a box that opens something.
class PickerBox extends StatelessWidget {
  /// The chosen value; null shows the [placeholder].
  final String? text;
  final String placeholder;

  /// Shown instead of the text, e.g. badges.
  final Widget? child;
  final IconData? leadingIcon;
  final IconData? trailingIcon;

  /// Null = disabled.
  final VoidCallback? onTap;

  /// Shows an x that clears the value.
  final VoidCallback? onClear;
  final double height;
  final TextStyle textStyle;

  const PickerBox({
    super.key,
    required this.text,
    required this.placeholder,
    this.leadingIcon,
    this.trailingIcon,
    required this.onTap,
    this.onClear,
    this.height = kControlHeight,
    this.textStyle = kTextSm,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final canClear = onClear != null && onTap != null && text != null;
    return Opacity(
      opacity: onTap == null ? 0.5 : 1,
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
            onTap: onTap,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: height),
              child: Row(
                children: [
                  const SizedBox(width: 12),
                  if (leadingIcon != null) ...[
                    Icon(leadingIcon, color: c.mutedForeground),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child:
                        child ??
                        Text(
                          text ?? placeholder,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textStyle.tabular.colored(
                            text == null ? c.mutedForeground : c.foreground,
                          ),
                        ),
                  ),
                  if (canClear)
                    Semantics(
                      button: true,
                      label: 'Clear selection',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onClear,
                        child: SizedBox(
                          width: 40,
                          height: height,
                          child: Icon(
                            LucideIcons.x,
                            size: 14,
                            color: c.mutedForeground,
                          ),
                        ),
                      ),
                    ),
                  if (trailingIcon != null)
                    Icon(
                      trailingIcon,
                      color: c.foreground.withValues(alpha: 0.5),
                    ),
                  const SizedBox(width: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
