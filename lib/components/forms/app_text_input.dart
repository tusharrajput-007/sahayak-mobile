import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// The website's text box. More than one of [lines] makes it a text area, and with a
/// [maxLength] that shows "120 / 500" below. Inside a form use AppTextField.
class AppTextInput extends StatefulWidget {
  final TextEditingController controller;

  /// For screen readers; the visible label is above the box.
  final String label;
  final String? hint;
  final IconData? icon;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final TextCapitalization capitalization;
  final int? maxLength;
  final int lines;

  /// The "120 / 500" under a text area.
  final bool showCount;
  final bool isPassword;

  /// A one-time code: digits only, spaced out.
  final bool isCode;
  final bool enabled;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onSubmitted;

  const AppTextInput({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.icon,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.capitalization = TextCapitalization.none,
    this.maxLength,
    this.lines = 1,
    this.showCount = true,
    this.isPassword = false,
    this.isCode = false,
    this.enabled = true,
    this.autofocus = false,
    this.onChanged,
    this.onSubmitted,
  });

  @override
  State<AppTextInput> createState() => _AppTextInputState();
}

class _AppTextInputState extends State<AppTextInput> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isArea = widget.lines > 1;
    final maxLength = widget.maxLength;

    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          gapPadding: 0, // else it is added to the side padding
          borderRadius: BorderRadius.circular(kRadiusMd),
          borderSide: BorderSide(color: color, width: width),
        );

    final field = Semantics(
      label: widget.label,
      child: TextField(
        controller: widget.controller,
        enabled: widget.enabled,
        autofocus: widget.autofocus,
        obscureText: widget.isPassword && !_visible,
        enableSuggestions: !widget.isPassword,
        autocorrect: !widget.isPassword,
        keyboardType: widget.isCode
            ? TextInputType.number
            : widget.keyboardType,
        textInputAction: widget.textInputAction,
        autofillHints: widget.autofillHints,
        textCapitalization: widget.capitalization,
        inputFormatters: [
          if (widget.isCode) FilteringTextInputFormatter.digitsOnly,
          if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
        ],
        minLines: isArea ? widget.lines : null,
        maxLines: isArea ? null : 1,
        onChanged: widget.onChanged,
        // Keeps the label and the error in view too when the page scrolls to the cursor
        scrollPadding: const EdgeInsets.all(48),
        onSubmitted: (_) => widget.onSubmitted?.call(),
        style: kTextBase
            .colored(
              widget.enabled
                  ? c.foreground
                  : c.foreground.withValues(alpha: 0.5),
            )
            .copyWith(
              fontFamily: widget.isCode ? 'monospace' : null,
              letterSpacing: widget.isCode ? 6.4 : null,
            ),
        decoration: InputDecoration(
          isDense: true,
          hintText: widget.hint,
          hintStyle: kTextBase.colored(c.mutedForeground),
          contentPadding: EdgeInsets.symmetric(
            horizontal: 12,
            vertical: isArea ? 8 : 6,
          ),
          prefixIcon: widget.icon == null
              ? null
              : Icon(widget.icon, size: 16, color: c.mutedForeground),
          prefixIconConstraints: const BoxConstraints(minWidth: 36),
          suffixIcon: widget.isPassword
              ? AppIconButton(
                  _visible ? LucideIcons.eyeOff : LucideIcons.eye,
                  label: _visible ? 'Hide password' : 'Show password',
                  size: 32,
                  color: c.mutedForeground,
                  onPressed: () => setState(() => _visible = !_visible),
                )
              : null,
          // The button's touch area may be taller than the box
          suffixIconConstraints: const BoxConstraints(
            maxHeight: kControlHeight,
          ),
          enabledBorder: border(c.input),
          disabledBorder: border(c.input.withValues(alpha: 0.5)),
          focusedBorder: border(c.primary, 1.5),
        ),
      ),
    );
    final input = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(kRadiusMd),
        boxShadow: kShadowSm,
      ),
      child: field,
    );
    if (!isArea || maxLength == null || !widget.showCount) return input;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 8,
      children: [
        input,
        ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) {
            final length = widget.controller.text.length;
            return Text(
              '$length / $maxLength',
              style: kTextXs.tabular.colored(
                length >= maxLength ? c.destructive : c.mutedForeground,
              ),
            );
          },
        ),
      ],
    );
  }
}
