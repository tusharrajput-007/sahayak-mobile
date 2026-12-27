import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/models/option.dart';
import 'package:sahayak_mobile/services/lookups.dart';
import 'package:sahayak_mobile/services/retry.dart';

/// Builds a dropdown with the rows of GET /lookups/[type]; they are null while they load.
class LookupBuilder extends StatefulWidget {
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
  State<LookupBuilder> createState() => _LookupBuilderState();
}

class _LookupBuilderState extends State<LookupBuilder> {
  // Kept, so a rebuild does not start the retries again
  late String _key;
  late Future<List<dynamic>> _rows;

  String get _wantedKey => '${widget.type} ${widget.query}';

  @override
  void initState() {
    super.initState();
    if (widget.enabled) _load();
  }

  @override
  void didUpdateWidget(LookupBuilder old) {
    super.didUpdateWidget(old);
    if (widget.enabled && (!old.enabled || _key != _wantedKey)) _load();
  }

  void _load() {
    _key = _wantedKey;
    final LookupBuilder(:type, :query) = widget;
    _rows = withRetries(
      () => fetchLookup(type, query: query),
      isStale: () => !mounted,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.builder(null);
    return FutureBuilder(
      key: ValueKey(_key), // no rows of another state meanwhile
      future: _rows,
      // A failed list is empty, not loading for ever
      builder: (_, snapshot) =>
          widget.builder(snapshot.hasError ? const [] : snapshot.data),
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
