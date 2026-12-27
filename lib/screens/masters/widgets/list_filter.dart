import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/forms/selects.dart';
import 'package:sahayak_mobile/models/option.dart';
import 'package:sahayak_mobile/screens/masters/widgets/lookup_builder.dart';
import 'package:sahayak_mobile/services/lookups.dart';

/// A select above a list. Its choices are fixed [options] or the rows of a [lookup].
class ListFilter {
  /// The name of the query parameter.
  final String key;
  final String label;

  /// The first choice, which means no filter.
  final String allLabel;
  final List<Option> options;
  final String? lookup;

  /// Fixed parameters of the [lookup].
  final Map<String, dynamic> query;

  /// The filter that must be chosen first, e.g. the state of a district. Its key is also the
  /// parameter of the [lookup].
  final String? parent;

  /// Replaces [allLabel] while the [parent] is not chosen. Without it the filter also works
  /// before the parent is chosen, with the rows of all parents.
  final String? noParentLabel;

  const ListFilter({
    required this.key,
    required this.label,
    required this.allLabel,
    this.options = const [],
    this.lookup,
    this.query = const {},
    this.parent,
    this.noParentLabel,
  });

  /// The same filter with only the rows for [query], e.g. the departments of one state.
  ListFilter of(Map<String, dynamic> query) => ListFilter(
    key: key,
    label: label,
    allLabel: allLabel,
    lookup: lookup,
    query: query,
  );
}

class FilterSelect extends StatelessWidget {
  final ListFilter filter;

  /// The chosen values of all filters of the list.
  final Map<String, String> values;
  final ValueChanged<String> onChanged;

  const FilterSelect({
    super.key,
    required this.filter,
    required this.values,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final parent = filter.parent;
    final parentValue = values[parent];
    final isReady =
        parent == null || parentValue != null || filter.noParentLabel == null;
    if (filter.lookup == null) return _select(filter.options, filter.allLabel);
    return LookupBuilder(
      filter.lookup!,
      query: {...filter.query, ?parent: parentValue},
      enabled: isReady,
      builder: (rows) => _select(
        lookupOptions(rows ?? const []),
        isReady ? filter.allLabel : filter.noParentLabel!,
      ),
    );
  }

  Widget _select(List<Option> options, String allLabel) => Semantics(
    label: filter.label,
    child: AppSelect(
      options: [
        Option('', allLabel),
        for (final o in options) Option(o.value, o.label), // no descriptions
      ],
      value: values[filter.key] ?? '',
      placeholder: filter.label,
      onChanged: onChanged,
    ),
  );
}
