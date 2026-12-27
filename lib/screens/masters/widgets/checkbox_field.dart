import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/forms/app_field.dart';
import 'package:sahayak_mobile/components/forms/app_form.dart';
import 'package:sahayak_mobile/components/forms/toggles.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// A checkbox of a form with a help text under its label.
class CheckboxField extends StatelessWidget {
  final AppForm form;
  final String name;
  final String label;
  final String help;
  final bool value;
  final ValueChanged<bool> onChanged;

  const CheckboxField({
    super.key,
    required this.form,
    required this.name,
    required this.label,
    required this.help,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => AppField(
    form: form,
    name: name,
    label: null,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CheckboxRow(
          label: label,
          value: value,
          onChanged: (value) {
            onChanged(value);
            form.picked(name);
          },
        ),
        Padding(
          padding: const EdgeInsets.only(left: 24), // under the label
          child: MutedText(help, style: kTextHelp),
        ),
      ],
    ),
  );
}
