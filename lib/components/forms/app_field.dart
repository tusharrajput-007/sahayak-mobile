import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/forms/app_form.dart';
import 'package:sahayak_mobile/components/forms/app_text_input.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// Label with a red star, the control, a help text and the error of field [name].
class AppField extends StatelessWidget {
  final AppForm form;
  final String name;

  /// Null when the control needs no visible label.
  final String? label;

  /// At the right end of the label's row, e.g. a count.
  final Widget? labelTrailing;
  final bool required;
  final String? help;
  final Widget child;

  /// Text fields are checked when the user leaves them; pickers are not.
  final bool checkOnLeave;

  const AppField({
    super.key,
    required this.form,
    required this.name,
    required this.label,
    this.labelTrailing,
    this.required = false,
    this.help,
    this.checkOnLeave = false,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: form,
    builder: (context, _) {
      final error = form.errorOf(name);
      return Focus(
        focusNode: form.nodeOf(name),
        onFocusChange: (hasFocus) {
          if (checkOnLeave && !hasFocus) form.left(name);
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            if (label != null)
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    FieldLabel(
                      label!,
                      required: required,
                      isError: error != null,
                    ),
                    ?labelTrailing,
                  ],
                ),
              ),
            child,
            if (help != null)
              Text(
                help!,
                style: kTextHelp.colored(context.colors.mutedForeground),
              ),
            if (error != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: kTextHelp.medium.colored(context.colors.destructive),
                ),
              ),
          ],
        ),
      );
    },
  );
}

class FieldLabel extends StatelessWidget {
  final String label;
  final bool required;
  final bool isError;

  const FieldLabel(
    this.label, {
    super.key,
    this.required = false,
    this.isError = false,
  });

  @override
  Widget build(BuildContext context) {
    final red = context.colors.destructive;
    return Text.rich(
      TextSpan(
        text: label,
        style: TextStyle(
          fontSize: 14,
          height: 1,
          fontWeight: FontWeight.w500,
          color: isError ? red : null,
        ),
        children: [
          if (required)
            WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              child: Padding(
                padding: const EdgeInsets.only(left: 2),
                child: Text(
                  '*',
                  style: TextStyle(height: 1, color: red),
                  textScaler: TextScaler.noScaling, // the span already scales
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A text field of a form: [AppField] with an [AppTextInput] in it.
class AppTextField extends StatelessWidget {
  final AppForm form;
  final String name;
  final String label;
  final TextEditingController controller;
  final bool required;
  final String? help;
  final String? hint;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final TextCapitalization capitalization;
  final int? maxLength;
  final int lines;
  final bool isPassword;
  final bool enabled;
  final VoidCallback? onSubmitted;

  const AppTextField({
    super.key,
    required this.form,
    required this.name,
    required this.label,
    required this.controller,
    this.required = false,
    this.help,
    this.hint,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.capitalization = TextCapitalization.none,
    this.maxLength,
    this.lines = 1,
    this.isPassword = false,
    this.enabled = true,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) => AppField(
    form: form,
    name: name,
    label: label,
    required: required,
    help: help,
    checkOnLeave: true,
    child: AppTextInput(
      controller: controller,
      label: label,
      hint: hint,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      capitalization: capitalization,
      maxLength: maxLength,
      lines: lines,
      isPassword: isPassword,
      enabled: enabled,
      onChanged: (_) => form.changed(name),
      onSubmitted: onSubmitted,
    ),
  );
}
