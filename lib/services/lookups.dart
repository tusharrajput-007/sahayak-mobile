import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/models/option.dart';
import 'package:sahayak_mobile/services/api.dart';

final _cache = <Uri, ({DateTime until, Future<List<dynamic>> rows})>{};

/// The active rows of a dropdown list, kept for a minute. [type] is the end of the path:
/// states, districts, blocks, departments, designations, disaster-types, team-types, users,
/// roles, response-teams. Each row has "id", "label" and extras of its type.
///
/// It asks once: a LiveQuery tries again by itself, other callers use withRetries.
Future<List<dynamic>> fetchLookup(String type, {Map<String, dynamic>? query}) {
  final path = '/lookups/$type';
  final key = apiUrl(path, query);
  final now = DateTime.now();
  final cached = _cache[key];
  if (cached != null && now.isBefore(cached.until)) return cached.rows;

  final rows = api.get(path, query: query).then<List<dynamic>>((rows) => rows);
  _cache[key] = (until: now.add(kLookupCache), rows: rows);
  // A failed call must not stay for a minute
  rows.then<void>((_) {}, onError: (_) => _cache.remove(key));
  return rows;
}

/// Call after saving a master, and at logout: another user may see other rows.
void clearLookups() => _cache.clear();

List<Option> lookupOptions(List<dynamic> rows) => [
  for (final row in rows) Option(row['id'], row['label']),
];
