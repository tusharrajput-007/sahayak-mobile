import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/forms/app_field.dart';
import 'package:sahayak_mobile/components/forms/app_form.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/screens/masters/widgets/master_form_sheet.dart';
import 'package:sahayak_mobile/screens/masters/widgets/read_only_field.dart';
import 'package:sahayak_mobile/screens/masters/widgets/validators.dart';

/// A text field of a [NameMasterForm].
class NameMasterField {
  final String name;
  final String label;
  final int maxLength;
  final String hint;
  final String? help;
  final bool required;
  final TextInputType? keyboardType;
  final TextCapitalization capitalization;
  final Validator Function(TextEditingController controller)? validator;

  const NameMasterField({
    required this.name,
    required this.label,
    required this.maxLength,
    required this.hint,
    this.help,
    this.required = false,
    this.keyboardType,
    this.capitalization = TextCapitalization.none,
    this.validator,
  });
}

/// The form of the masters that have only text fields: States, Designations, Disaster Types
/// and Team Types.
class NameMasterForm extends StatefulWidget {
  final String resource;
  final String noun;
  final MasterRecord? record;
  final String disableText;
  final List<NameMasterField> fields;

  /// Shows the generated number of the record under this label.
  final String? idLabel;

  const NameMasterForm({
    super.key,
    required this.resource,
    required this.noun,
    required this.record,
    required this.disableText,
    required this.fields,
    this.idLabel,
  });

  @override
  State<NameMasterForm> createState() => _NameMasterFormState();
}

class _NameMasterFormState extends State<NameMasterForm> {
  late final _texts = {
    for (final field in widget.fields)
      field: TextEditingController(text: widget.record?[field.name]),
  };
  late final _form = AppForm({
    for (final MapEntry(key: field, value: text) in _texts.entries)
      field.name: field.validator?.call(text) ?? () => null,
  }, values: () => [for (final text in _texts.values) text.text]);

  @override
  void dispose() {
    _form.dispose();
    for (final text in _texts.values) {
      text.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MasterFormSheet(
    resource: widget.resource,
    noun: widget.noun,
    record: widget.record,
    disableText: widget.disableText,
    form: _form,
    body: () => {
      for (final MapEntry(key: field, value: text) in _texts.entries)
        field.name: text.text,
    },
    children: [
      if (widget.idLabel != null && widget.record != null)
        ReadOnlyField(
          label: widget.idLabel!,
          value: '${widget.record!['code']}',
        ),
      for (final MapEntry(key: field, value: text) in _texts.entries)
        AppTextField(
          form: _form,
          name: field.name,
          label: field.label,
          controller: text,
          required: field.required,
          maxLength: field.maxLength,
          hint: field.hint,
          help: field.help,
          keyboardType: field.keyboardType,
          capitalization: field.capitalization,
        ),
    ],
  );
}
