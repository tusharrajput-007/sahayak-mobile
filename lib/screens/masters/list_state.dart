import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/screens/masters/widgets/list_filter.dart';

/// What the user chose on a list page: search, filters, sort and page.
class ListState {
  int page = 1;
  int pageSize = kDefaultPageSize;
  String search = '';

  /// The server's form: "name", or "-name" for Z to A. Null = its own order.
  String? sort;
  final filters = <String, String>{};

  /// The export takes the same rows, but all pages.
  Map<String, dynamic> get exportQuery => {
    'search': search,
    'sort': sort,
    ...filters,
  };

  Map<String, dynamic> get query => {
    'page': page,
    'pageSize': pageSize,
    ...exportQuery,
  };

  bool get isFiltered => search.isNotEmpty || filters.isNotEmpty;

  void setSearch(String text) {
    search = text;
    page = 1;
  }

  /// An empty [value] means all. Filters below it are cleared: a district of the old state
  /// would leave the list empty.
  void setFilter(String key, String value, List<ListFilter> all) {
    value.isEmpty ? filters.remove(key) : filters[key] = value;
    for (final child in all.where((f) => f.parent == key)) {
      setFilter(child.key, '', all);
    }
    page = 1;
  }

  /// First A to Z, then the other way round with every tap.
  void sortBy(String column) {
    sort = sort == column ? '-$column' : column;
    page = 1;
  }

  /// Page size and sort stay.
  void reset() {
    search = '';
    filters.clear();
    page = 1;
  }
}
