import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/forms/app_text_input.dart';
import 'package:sahayak_mobile/components/forms/toggles.dart';
import 'package:sahayak_mobile/components/skeleton.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// A row of GET /lookups/users.
class PickerUser {
  final String id;
  final String name;
  final String? designation;
  final String? department;
  final String email;

  PickerUser.fromJson(Map<String, dynamic> json)
    : id = json['id'],
      name = json['name'],
      designation = json['designation'],
      department = json['department'],
      email = json['email'] ?? '';

  /// "Team Lead · Fire Services"; null when neither is known.
  String? get role {
    final role = [?designation, ?department].join(' · ');
    return role.isEmpty ? null : role;
  }

  bool matches(String query) =>
      '$name\n${designation ?? ''}\n${department ?? ''}\n$email'
          .toLowerCase()
          .contains(query);
}

/// A searchable list of users to tick on and off. Give it a fixed height: the list scrolls
/// inside it.
class UserPicker extends StatefulWidget {
  /// Null while loading.
  final List<PickerUser>? users;
  final Set<String> selected;
  final ValueChanged<PickerUser> onToggle;

  /// Shown when there are no users at all.
  final String emptyText;
  final String searchHint;

  const UserPicker({
    super.key,
    required this.users,
    required this.selected,
    required this.onToggle,
    required this.emptyText,
    this.searchHint = 'Search users…',
  });

  @override
  State<UserPicker> createState() => _UserPickerState();
}

class _UserPickerState extends State<UserPicker> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    spacing: 8,
    children: [
      AppTextInput(
        controller: _search,
        label: widget.searchHint,
        hint: widget.searchHint,
        icon: LucideIcons.search,
        onChanged: (_) => setState(() {}),
      ),
      Expanded(child: _list()),
    ],
  );

  Widget _list() {
    final users = widget.users;
    if (users == null) return const _LoadingRows();

    final query = _search.text.trim().toLowerCase();
    final shown = users.where((u) => u.matches(query)).toList();
    if (shown.isEmpty) {
      return Center(
        child: Text(
          users.isEmpty ? widget.emptyText : 'No users match the search.',
          textAlign: TextAlign.center,
          style: kTextSm.colored(context.colors.mutedForeground),
        ),
      );
    }
    return ListView.separated(
      padding: EdgeInsets.zero,
      itemCount: shown.length,
      separatorBuilder: (_, _) => const SizedBox(height: 4),
      itemBuilder: (_, i) => _UserRow(
        user: shown[i],
        isSelected: widget.selected.contains(shown[i].id),
        onTap: () => widget.onToggle(shown[i]),
      ),
    );
  }
}

class _UserRow extends StatelessWidget {
  final PickerUser user;
  final bool isSelected;
  final VoidCallback onTap;

  const _UserRow({
    required this.user,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      checked: isSelected,
      child: Material(
        color: isSelected
            ? c.primary.withValues(alpha: 0.1)
            : Colors.transparent,
        shape: RoundedRectangleBorder(
          side: BorderSide(
            color: isSelected
                ? c.primary.withValues(alpha: 0.4)
                : Colors.transparent,
          ),
          borderRadius: BorderRadius.circular(kRadiusMd),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: CheckMark(isSelected),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.name, style: kTextSm.medium),
                      Text(
                        user.role ?? '—',
                        style: kTextXs.colored(c.mutedForeground),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadingRows extends StatelessWidget {
  const _LoadingRows();

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(8),
    physics: const NeverScrollableScrollPhysics(),
    children: [
      for (var i = 0; i < 4; i++) ...const [
        Skeleton(height: 16, widthFactor: 2 / 3),
        SizedBox(height: 6),
        Skeleton(height: 12, widthFactor: 0.5),
        SizedBox(height: 20),
      ],
    ],
  );
}
