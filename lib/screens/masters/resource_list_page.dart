import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/app_dialog.dart';
import 'package:sahayak_mobile/components/app_menu.dart';
import 'package:sahayak_mobile/components/app_sheet.dart';
import 'package:sahayak_mobile/components/export_button.dart';
import 'package:sahayak_mobile/components/forms/app_text_input.dart';
import 'package:sahayak_mobile/components/layout/app_page.dart';
import 'package:sahayak_mobile/components/layout/masters_tabs.dart';
import 'package:sahayak_mobile/components/paged_card.dart';
import 'package:sahayak_mobile/components/states.dart';
import 'package:sahayak_mobile/components/toast.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/navigation.dart';
import 'package:sahayak_mobile/screens/masters/list_state.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/screens/masters/widgets/list_column.dart';
import 'package:sahayak_mobile/screens/masters/widgets/list_filter.dart';
import 'package:sahayak_mobile/screens/masters/widgets/record_card.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/services/live_events.dart';
import 'package:sahayak_mobile/services/live_query.dart';
import 'package:sahayak_mobile/services/lookups.dart';
import 'package:sahayak_mobile/services/session.dart';

/// The lists as they were left. Only a page that goes back with [kBackToList] gets its list
/// again; opened any other way, a list starts without search and filters.
final _leftLists = <(String? userId, String path), ListState>{};

/// Which permissions a list asks for; null = nobody may do it here.
typedef ListRights = ({String? create, String? edit, String? toggle});

/// The words of the status toggle where "Disable" alone would mislead.
class ToggleTexts {
  final String enable;
  final String disable;
  final String Function(String name) confirmTitle;
  final String Function(String name, bool isActive) done;

  const ToggleTexts({
    this.enable = 'Enable',
    this.disable = 'Disable',
    this.confirmTitle = _confirmTitle,
    this.done = _done,
  });

  static String _confirmTitle(String name) => 'Disable $name?';
  static String _done(String name, bool isActive) =>
      '$name ${isActive ? 'enabled' : 'disabled'}.';
}

/// The standard page of a master: Export and Add, search, filters, sort, the records with
/// their row menu, and page buttons. What the user may not do is hidden.
class ResourceListPage extends StatefulWidget {
  final NavItem item;

  /// The start of the permissions and, without a [path], the path in the API, e.g. "team-types".
  final String resource;
  final String? path;
  final ListRights? rights;
  final String description;
  final List<ListColumn> columns;
  final List<ListFilter> filters;
  final String searchHint;
  final String addLabel;
  final String emptyTitle;
  final String emptyDescription;
  final IconData? emptyIcon;
  final String disableText;
  final ToggleTexts toggleTexts;
  final bool exportable;

  /// The form sheet; without a record it adds one.
  final Widget Function(MasterRecord? record)? formBuilder;

  /// Opens a page instead of the [formBuilder]'s sheet.
  final void Function(MasterRecord? record)? onOpenForm;
  final void Function(MasterRecord record)? onRowTap;

  /// More items of the row menu, after Edit.
  final List<Widget> Function(MasterRecord record)? extraActions;

  /// Rows the user may not edit or toggle although the permission is there.
  final bool Function(MasterRecord record)? canEditRow;
  final bool Function(MasterRecord record)? canToggleRow;
  final String Function(MasterRecord record) nameOf;

  /// Replaces the page header; gets its buttons (Export and Add).
  final Widget Function(ResourceListPageState list, List<Widget> actions)?
  headerBuilder;

  /// Live events that mean "fetch again".
  final bool Function(LiveEvent event)? refreshOn;

  /// A record was added, edited or toggled.
  final VoidCallback? onChanged;

  const ResourceListPage({
    super.key,
    required this.item,
    required this.resource,
    this.path,
    this.rights,
    this.description = '',
    required this.columns,
    this.filters = const [kStatusFilter],
    required this.searchHint,
    required this.addLabel,
    required this.emptyTitle,
    required this.emptyDescription,
    this.emptyIcon,
    required this.disableText,
    this.toggleTexts = const ToggleTexts(),
    this.exportable = true,
    this.formBuilder,
    this.onOpenForm,
    this.onRowTap,
    this.extraActions,
    this.canEditRow,
    this.canToggleRow,
    this.nameOf = _name,
    this.headerBuilder,
    this.refreshOn,
    this.onChanged,
  }) : assert(formBuilder != null || onOpenForm != null);

  static String _name(MasterRecord record) => record['name'];

  @override
  State<ResourceListPage> createState() => ResourceListPageState();
}

class ResourceListPageState extends State<ResourceListPage> {
  late final Session _session = context.read<Session>();
  late final _listKey = (_session.user?.id, _path);
  late final ListState _list = _openList();
  late final _search = TextEditingController(text: _list.search);
  late final LiveQuery<ApiPage> _records;
  Timer? _searchTimer;

  late final _path = '/${widget.path ?? widget.resource}';
  late final ListRights _rights =
      widget.rights ??
      (
        create: '${widget.resource}:create',
        edit: '${widget.resource}:edit',
        toggle: '${widget.resource}:toggle',
      );

  /// The chosen filters by name, e.g. "stateId".
  Map<String, String> get filters => _list.filters;

  bool _can(String? permission) =>
      permission != null && _session.can(permission);

  ListState _openList() {
    final left = _leftLists.remove(_listKey);
    final isBack = GoRouter.of(context).state.extra == kBackToList;
    return isBack && left != null ? left : ListState();
  }

  @override
  void initState() {
    super.initState();
    _records = LiveQuery(_load, refreshOn: widget.refreshOn);
  }

  @override
  void dispose() {
    _leftLists[_listKey] = _list;
    _searchTimer?.cancel();
    _search.dispose();
    _records.dispose();
    super.dispose();
  }

  Future<ApiPage> _load() async {
    final query = _list.query;
    final result = await api.getPage(_path, query: query);
    if (result.rows.isNotEmpty || result.total == 0) return result;
    // The user chose something else meanwhile: LiveQuery drops this answer
    if (!mapEquals(query, _list.query)) return result;
    // The last page is gone, e.g. its only record was disabled under the filter "Enabled"
    _list.page = (result.total / _list.pageSize).ceil();
    return api.getPage(_path, query: _list.query);
  }

  /// Changes what the list shows; the old rows stay until the new ones are here.
  void _change(VoidCallback change) {
    _searchTimer?.cancel();
    setState(() {
      // Text typed just before a filter was picked counts too
      final text = _search.text.trim();
      if (text != _list.search) _list.setSearch(text);
      change();
    });
    _records.error == null ? _records.refresh() : _records.reload();
  }

  void _onSearchChanged(String _) {
    _searchTimer?.cancel();
    _searchTimer = Timer(kSearchDebounce, () {
      if (_search.text.trim() != _list.search) _change(() {});
    });
  }

  void _reset() {
    _search.clear();
    _change(_list.reset);
  }

  /// Fetches again after a change of the records.
  void refresh() {
    clearLookups();
    if (!mounted) return;
    _change(() {});
    widget.onChanged?.call();
  }

  Future<void> _openForm([MasterRecord? record]) async {
    if (widget.onOpenForm case final open?) return open(record);
    await showAppSheet<void>(context, (_) => widget.formBuilder!(record));
    // Also after Cancel: the details may be saved although the status was refused
    refresh();
  }

  Future<void> _setActive(MasterRecord record, bool isActive) async {
    await api.patch('$_path/${record['id']}/status', {'isActive': isActive});
    showToast(widget.toggleTexts.done(widget.nameOf(record), isActive));
    refresh();
  }

  Future<void> _enable(MasterRecord record) async {
    try {
      await _setActive(record, true);
    } catch (e) {
      showErrorToast(e);
    }
  }

  void _askDisable(MasterRecord record) => showConfirm(
    context,
    title: widget.toggleTexts.confirmTitle(widget.nameOf(record)),
    description: widget.disableText,
    confirmLabel: 'Disable',
    destructive: true,
    onConfirm: () => _setActive(record, false),
  );

  List<Widget> _actionsOf(MasterRecord record) {
    final canEdit =
        _can(_rights.edit) && (widget.canEditRow?.call(record) ?? true);
    final canToggle =
        _can(_rights.toggle) && (widget.canToggleRow?.call(record) ?? true);
    final items = [
      if (canEdit)
        AppMenuItem(
          'Edit',
          icon: LucideIcons.pencil,
          onPressed: () => _openForm(record),
        ),
      ...?widget.extraActions?.call(record),
    ];
    return [
      ...items,
      if (items.isNotEmpty && canToggle) const AppMenuDivider(),
      if (canToggle)
        record['isActive']
            ? AppMenuItem(
                widget.toggleTexts.disable,
                icon: LucideIcons.powerOff,
                destructive: true,
                onPressed: () => _askDisable(record),
              )
            : AppMenuItem(
                widget.toggleTexts.enable,
                icon: LucideIcons.power,
                onPressed: () => _enable(record),
              ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    context.watch<Session>(); // a new login may change the permissions
    final addButton = _can(_rights.create)
        ? AppButton(
            widget.addLabel,
            icon: LucideIcons.plus,
            onPressed: _openForm,
          )
        : null;
    final actions = [
      if (widget.exportable)
        ExportButton(path: _path, query: _list.exportQuery),
      ?addButton,
    ];
    return AppPage(
      banner: const MastersTabs(),
      children: [
        widget.headerBuilder?.call(this, actions) ??
            PageHeader(
              title: widget.item.title,
              description: widget.description,
              actions: actions,
            ),
        _toolbar(),
        const SizedBox(height: 12),
        ListenableBuilder(
          listenable: _records,
          builder: (_, _) => PagedCard(
            data: _records.data,
            error: _records.error,
            onRetry: _records.reload,
            empty: _empty(addButton),
            page: _list.page,
            pageSize: _list.pageSize,
            onPageChanged: (page, pageSize) => _change(
              () => _list
                ..page = page
                ..pageSize = pageSize,
            ),
            rowBuilder: (record) => RecordCard(
              key: ValueKey(record['id']),
              record: record,
              columns: widget.columns,
              name: widget.nameOf(record),
              actions: _actionsOf(record),
              onTap: widget.onRowTap,
            ),
          ),
        ),
      ],
    );
  }

  Widget _toolbar() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      AppTextInput(
        controller: _search,
        label: 'Search',
        hint: widget.searchHint,
        icon: LucideIcons.search,
        maxLength: kSearchMaxLength,
        textInputAction: TextInputAction.search,
        onChanged: _onSearchChanged,
      ),
      for (final filter in widget.filters)
        FilterSelect(
          filter: filter,
          values: _list.filters,
          onChanged: (value) =>
              _change(() => _list.setFilter(filter.key, value, widget.filters)),
        ),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 8,
        runSpacing: 8,
        children: [
          _SortButton(
            columns: widget.columns,
            sort: _list.sort,
            onPicked: (column) => _change(() => _list.sortBy(column)),
          ),
          if (_list.isFiltered)
            AppButton(
              'Reset filters',
              trailingIcon: LucideIcons.x,
              kind: ButtonKind.ghost,
              onPressed: _reset,
            ),
        ],
      ),
    ],
  );

  Widget _empty(Widget? addButton) => _list.isFiltered
      ? EmptyState(
          icon: widget.emptyIcon ?? widget.item.icon,
          title: 'No matches',
          description: 'Nothing matches the search or filters.',
          action: AppButton(
            'Reset filters',
            kind: ButtonKind.outline,
            size: ButtonSize.small,
            onPressed: _reset,
          ),
        )
      : EmptyState(
          icon: widget.emptyIcon ?? widget.item.icon,
          title: widget.emptyTitle,
          description: widget.emptyDescription,
          action: addButton,
        );
}

/// Stands for the column headers of the website's table, which its phone layout has not.
class _SortButton extends StatelessWidget {
  final List<ListColumn> columns;
  final String? sort;
  final ValueChanged<String> onPicked;

  const _SortButton({
    required this.columns,
    required this.sort,
    required this.onPicked,
  });

  @override
  Widget build(BuildContext context) {
    final isDescending = sort?.startsWith('-') ?? false;
    final sortedId = isDescending ? sort!.substring(1) : sort;
    final arrow = isDescending ? LucideIcons.arrowDown : LucideIcons.arrowUp;
    final sorted = columns.where((c) => c.id == sortedId).firstOrNull;
    return AppMenu(
      width: kSortMenuWidth,
      items: [
        const AppMenuLabel('Sort by'),
        for (final column in columns.where((c) => c.sortable))
          AppMenuItem(
            column.label,
            icon: column == sorted ? arrow : LucideIcons.chevronsUpDown,
            onPressed: () => onPicked(column.id),
          ),
      ],
      builder: (_, toggle) => AppButton(
        sorted == null ? 'Sort' : 'Sort: ${sorted.label}',
        icon: sorted == null ? LucideIcons.chevronsUpDown : arrow,
        kind: ButtonKind.outline,
        onPressed: toggle,
      ),
    );
  }
}
