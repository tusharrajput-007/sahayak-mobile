import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/forms/app_field.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// A label above a control, in the small dialogs that are checked as a whole.
class LabeledField extends StatelessWidget {
  final String label;
  final bool required;
  final Widget child;

  const LabeledField(
    this.label, {
    super.key,
    this.required = false,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      FieldLabel(label, required: required),
      child,
    ],
  );
}

/// The red line under the fields of such a dialog.
class ErrorLine extends StatelessWidget {
  final String message;
  final TextStyle style;

  const ErrorLine(this.message, {super.key, this.style = kTextSm});

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(message, style: style.colored(context.colors.destructive)),
  );
}
