import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/forms/app_field.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// A value shown in a form but never sent, e.g. the generated State ID.
class ReadOnlyField extends StatelessWidget {
  final String label;
  final String value;

  const ReadOnlyField({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      FieldLabel(label),
      Container(
        constraints: const BoxConstraints(minHeight: kControlHeight),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: context.colors.muted.withValues(alpha: 0.5),
          border: Border.all(color: context.colors.input),
          borderRadius: BorderRadius.circular(kRadiusMd),
        ),
        child: Text(value, style: kTextBase.tabular),
      ),
    ],
  );
}
