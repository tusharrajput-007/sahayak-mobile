import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/models/option.dart';
import 'package:sahayak_mobile/services/lookups.dart';

/// Builds a dropdown with the rows of GET /lookups/[type]; they are null while they load.
class LookupBuilder extends StatelessWidget {
  final String type;
  final Map<String, dynamic> query;

  /// False while something that [query] needs is not chosen yet.
  final bool enabled;
  final Widget Function(List<dynamic>? rows) builder;

  const LookupBuilder(
    this.type, {
    super.key,
    this.query = const {},
    this.enabled = true,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    if (!enabled) return builder(null);
    return FutureBuilder(
      key: ValueKey('$type $query'), // no rows of another state meanwhile
      // Cached, so a rebuild gets the same future
      future: fetchLookup(type, query: query),
      // A failed list is empty, not loading for ever
      builder: (_, snapshot) =>
          builder(snapshot.hasError ? const [] : snapshot.data),
    );
  }
}

/// The choices of a form, with the values the record already has ([current]) when they were
/// disabled since.
List<Option> optionsWithCurrent(List<dynamic>? rows, List<dynamic> current) {
  final options = lookupOptions(rows ?? const []);
  final known = {for (final option in options) option.value};
  // Only the loaded list can tell that a value is disabled
  final suffix = rows == null ? '' : ' (disabled)';
  return [
    ...options,
    for (final value in current)
      if (!known.contains(value['id']))
        Option(value['id'], '${value['name']}$suffix'),
  ];
}

/// The label of [value], or [unknown] (else the value itself) when it is not known.
String labelOf(List<Option> options, String value, {String? unknown}) =>
    options.where((o) => o.value == value).firstOrNull?.label ??
    unknown ??
    value;
