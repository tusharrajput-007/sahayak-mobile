import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/forms/app_field.dart';
import 'package:sahayak_mobile/components/forms/app_form.dart';
import 'package:sahayak_mobile/components/forms/selects.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/screens/masters/widgets/lookup_builder.dart';

/// A required select of a form with the rows of another master, e.g. the state of a district.
class LookupField extends StatelessWidget {
  final AppForm form;
  final String name;
  final String label;
  final String lookup;
  final Map<String, dynamic> query;
  final String? value;

  /// The value the record already has; it stays a choice when it was disabled since.
  final MasterRecord? current;
  final String placeholder;

  /// False while [query] is incomplete or the value may not change.
  final bool enabled;
  final ValueChanged<String> onChanged;

  const LookupField({
    super.key,
    required this.form,
    required this.name,
    required this.label,
    required this.lookup,
    this.query = const {},
    required this.value,
    required this.current,
    required this.placeholder,
    this.enabled = true,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => AppField(
    form: form,
    name: name,
    label: label,
    required: true,
    child: LookupBuilder(
      lookup,
      query: query,
      enabled: enabled,
      builder: (rows) => AppSelect(
        options: optionsWithCurrent(rows, [?current]),
        value: value,
        placeholder: placeholder,
        enabled: enabled,
        onChanged: (id) {
          onChanged(id);
          form.picked(name);
        },
      ),
    ),
  );
}
