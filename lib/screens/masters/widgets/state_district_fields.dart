import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/forms/app_form.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/screens/masters/widgets/lookup_field.dart';

/// "State" and "District" of a block or village; another state clears the district. The state
/// of a saved [record] is fixed.
class StateDistrictFields extends StatelessWidget {
  final AppForm form;
  final MasterRecord? record;
  final String? stateId;
  final String? districtId;

  /// Called only when one of them is really another one.
  final void Function(String stateId, String? districtId) onChanged;

  const StateDistrictFields({
    super.key,
    required this.form,
    required this.record,
    required this.stateId,
    required this.districtId,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 20, // as between the other fields of a sheet
    children: [
      LookupField(
        form: form,
        name: 'stateId',
        label: 'State',
        lookup: 'states',
        value: stateId,
        current: record?['state'],
        placeholder: 'Select state',
        enabled: record == null,
        onChanged: (id) {
          if (id != stateId) onChanged(id, null);
        },
      ),
      LookupField(
        form: form,
        name: 'districtId',
        label: 'District',
        lookup: 'districts',
        query: {'stateId': stateId},
        value: districtId,
        current: record?['district'],
        placeholder: stateId == null
            ? 'Select a state first'
            : 'Select district',
        enabled: stateId != null,
        onChanged: (id) {
          if (id != districtId) onChanged(stateId!, id);
        },
      ),
    ],
  );
}
