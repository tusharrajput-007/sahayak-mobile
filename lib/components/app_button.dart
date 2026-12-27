import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/spinner.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

enum ButtonKind { primary, destructive, outline, secondary, ghost, link }

enum ButtonSize {
  normal(kControlHeight, 16, kTextSm),
  small(kControlHeightSm, 12, kTextXs),
  tiny(28, 10, kTextXs);

  final double height;
  final double padding;
  final TextStyle text;

  const ButtonSize(this.height, this.padding, this.text);
}

/// The website's button. Without [onPressed] it is disabled; while [busy] it shows a spinner
/// in place of the icon and cannot be pressed.
class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final IconData? trailingIcon;

  /// After the label, e.g. a count.
  final Widget? trailing;

  /// Text and icon colour, when it is not the one of the [kind].
  final Color? color;
  final ButtonKind kind;
  final ButtonSize size;
  final bool busy;

  /// The touch area is 48 high even when the button is drawn smaller; it takes that room.
  final bool padded;

  const AppButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.icon,
    this.trailingIcon,
    this.trailing,
    this.kind = ButtonKind.primary,
    this.size = ButtonSize.normal,
    this.busy = false,
    this.color,
    this.padded = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    final textColor = color == null ? null : WidgetStatePropertyAll(color);
    return TextButton(
      onPressed: enabled ? onPressed : null,
      style: buttonStyle(context.colors, kind, enabled: enabled).copyWith(
        foregroundColor: textColor,
        iconColor: textColor,
        tapTargetSize: padded ? MaterialTapTargetSize.padded : null,
        minimumSize: WidgetStatePropertyAll(Size(0, size.height)),
        padding: WidgetStatePropertyAll(
          EdgeInsets.symmetric(
            horizontal: kind == ButtonKind.link ? 0 : size.padding,
            vertical: 4,
          ),
        ),
        textStyle: WidgetStatePropertyAll(
          size.text.medium.copyWith(fontFamily: 'Inter'),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 8,
        children: [
          if (busy) const Spinner() else if (icon != null) Icon(icon, size: 16),
          Flexible(child: Text(label, textAlign: TextAlign.center)),
          if (trailingIcon != null) Icon(trailingIcon, size: 16),
          ?trailing,
        ],
      ),
    );
  }
}

/// A square button with only an icon. Its touch area is 48 even when it is drawn smaller.
class AppIconButton extends StatelessWidget {
  final IconData icon;

  /// Read by screen readers and shown on a long press.
  final String label;
  final VoidCallback? onPressed;
  final double size;
  final double iconSize;
  final Color? color;
  final ButtonKind kind;

  const AppIconButton(
    this.icon, {
    super.key,
    required this.label,
    required this.onPressed,
    this.size = kControlHeight,
    this.iconSize = 16,
    this.color,
    this.kind = ButtonKind.ghost,
  });

  @override
  Widget build(BuildContext context) {
    final style = buttonStyle(context.colors, kind, enabled: onPressed != null);
    final iconColor = color == null ? null : WidgetStatePropertyAll(color);
    return IconButton(
      onPressed: onPressed,
      tooltip: label,
      icon: Icon(icon, size: iconSize),
      style: style.copyWith(
        foregroundColor: iconColor,
        iconColor: iconColor,
        fixedSize: WidgetStatePropertyAll(Size.square(size)),
        minimumSize: const WidgetStatePropertyAll(Size.zero),
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
    );
  }
}

/// Colours and frame of a [kind]; pressed fills are 90% like the website's hover.
ButtonStyle buttonStyle(AppColors c, ButtonKind kind, {required bool enabled}) {
  final (Color fill, Color pressed, Color text) = switch (kind) {
    ButtonKind.primary => (
      c.primary,
      c.primary.withValues(alpha: 0.9),
      c.primaryForeground,
    ),
    ButtonKind.destructive => (
      c.destructive,
      c.destructive.withValues(alpha: 0.9),
      c.destructiveForeground,
    ),
    ButtonKind.secondary => (
      c.muted,
      c.muted.withValues(alpha: 0.8),
      c.accentForeground,
    ),
    ButtonKind.outline => (c.background, c.muted, c.foreground),
    ButtonKind.ghost => (Colors.transparent, c.muted, c.foreground),
    ButtonKind.link => (Colors.transparent, Colors.transparent, c.primary),
  };
  final radius = BorderRadius.circular(kRadiusMd);

  return ButtonStyle(
    // Drawn here because Flutter's own button has no website shadow, and because a disabled
    // button fades as a whole: a text faded on its own would sink into the fill
    backgroundBuilder: (_, states, child) => Opacity(
      opacity: enabled ? 1 : 0.5,
      child: AnimatedContainer(
        duration: kFast,
        decoration: BoxDecoration(
          color: states.contains(WidgetState.pressed) ? pressed : fill,
          borderRadius: radius,
          border: kind == ButtonKind.outline
              ? Border.all(color: c.input)
              : null,
          boxShadow: switch (kind) {
            ButtonKind.primary => kShadow,
            ButtonKind.ghost || ButtonKind.link => null,
            _ => kShadowSm,
          },
        ),
        child: child,
      ),
    ),
    foregroundColor: WidgetStatePropertyAll(text),
    iconColor: WidgetStatePropertyAll(text),
    overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    elevation: const WidgetStatePropertyAll(0),
    shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: radius)),
    animationDuration: kFast,
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    visualDensity: VisualDensity.standard,
  );
}
