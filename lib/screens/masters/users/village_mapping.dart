import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/forms/app_field.dart';
import 'package:sahayak_mobile/components/forms/app_form.dart';
import 'package:sahayak_mobile/components/forms/app_text_input.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/constants.dart';
import 'package:sahayak_mobile/models/option.dart';
import 'package:sahayak_mobile/screens/masters/masters_constants.dart';
import 'package:sahayak_mobile/screens/masters/users/users_constants.dart';
import 'package:sahayak_mobile/screens/masters/widgets/fieldset.dart';
import 'package:sahayak_mobile/screens/masters/widgets/lookup_builder.dart';
import 'package:sahayak_mobile/screens/masters/widgets/multi_select.dart';
import 'package:sahayak_mobile/screens/masters/widgets/text_badge.dart';
import 'package:sahayak_mobile/services/api.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// Where a Field User or Duty Officer works: whole blocks and single villages.
class VillageMapping extends StatelessWidget {
  final AppForm form;

  /// The states of the user, joined with commas; blocks and villages come from them.
  final String stateIds;
  final List<String> blockIds;
  final ValueChanged<List<String>> onBlocksChanged;

  /// Blocks saved on the user: a disabled one is in no list.
  final List<dynamic> savedBlocks;

  /// Rows with "id", "label" and "blockId".
  final List<dynamic> villages;
  final ValueChanged<List<dynamic>> onVillagesChanged;

  const VillageMapping({
    super.key,
    required this.form,
    required this.stateIds,
    required this.blockIds,
    required this.onBlocksChanged,
    required this.savedBlocks,
    required this.villages,
    required this.onVillagesChanged,
  });

  List<Option> _blockOptions(List<dynamic>? rows) {
    final known = {for (final block in rows ?? const []) block['id']};
    final suffix = rows == null ? '' : ', disabled';
    return [
      for (final block in rows ?? const [])
        Option(block['id'], '${block['label']} (${block['district']})'),
      for (final block in savedBlocks)
        if (!known.contains(block['id']))
          Option(block['id'], '${block['name']} (${block['district']}$suffix)'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final hasStates = stateIds.isNotEmpty;
    return Fieldset(
      title: 'Villages',
      children: [
        const MutedText(
          'Where this user works: whole blocks (all their villages, also ones added later) and single villages.',
        ),
        AppField(
          form: form,
          name: 'blockIds',
          label: 'All villages of these blocks',
          child: LookupBuilder(
            'blocks',
            query: {'stateIds': stateIds},
            enabled: hasStates,
            builder: (rows) => MultiSelect(
              options: _blockOptions(rows),
              values: blockIds,
              enabled: rows != null,
              placeholder: hasStates
                  ? 'No whole blocks'
                  : 'Select states first',
              searchHint: 'Search blocks…',
              onChanged: onBlocksChanged,
            ),
          ),
        ),
        AppField(
          form: form,
          name: 'villageIds',
          label: 'Single villages',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              if (villages.isNotEmpty)
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (final village in villages)
                      RemovableBadge(
                        village['label'],
                        onRemove: () => onVillagesChanged([
                          ...villages.where((v) => v['id'] != village['id']),
                        ]),
                      ),
                  ],
                ),
              _VillageSearch(
                key: ValueKey(stateIds), // other states, other villages
                stateIds: stateIds,
                noteOf: (village) {
                  if (villages.any((v) => v['id'] == village['id'])) {
                    return 'Added';
                  }
                  return blockIds.contains(village['blockId'])
                      ? 'Whole block mapped'
                      : null;
                },
                onAdd: (village) => onVillagesChanged([...villages, village]),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A search on the server: there are far too many villages to load them all.
class _VillageSearch extends StatefulWidget {
  final String stateIds;

  /// Why a found village cannot be added; null = it can.
  final String? Function(dynamic village) noteOf;
  final ValueChanged<dynamic> onAdd;

  const _VillageSearch({
    super.key,
    required this.stateIds,
    required this.noteOf,
    required this.onAdd,
  });

  @override
  State<_VillageSearch> createState() => _VillageSearchState();
}

class _VillageSearchState extends State<_VillageSearch> {
  final _text = TextEditingController();
  Timer? _timer;
  Future<ApiPage>? _found;

  @override
  void dispose() {
    _timer?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _onChanged(String _) {
    _timer?.cancel();
    _timer = Timer(kSearchDebounce, () {
      final query = _text.text.trim();
      setState(() {
        _found = query.length < kVillageSearchMin
            ? null
            : api.getPage(
                '/lookups/villages',
                query: {'q': query, 'stateIds': widget.stateIds},
              );
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasStates = widget.stateIds.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        AppTextInput(
          controller: _text,
          label: 'Single villages',
          hint: hasStates
              ? 'Type 2 or more letters of a village name or its LGD code'
              : 'Select states first',
          icon: LucideIcons.search,
          enabled: hasStates,
          maxLength: kSearchMaxLength,
          onChanged: _onChanged,
        ),
        if (_found != null)
          Container(
            constraints: const BoxConstraints(maxHeight: kInnerListHeight),
            decoration: BoxDecoration(
              border: Border.all(color: context.colors.border),
              borderRadius: BorderRadius.circular(kRadiusMd),
            ),
            child: FutureBuilder(future: _found, builder: _results),
          ),
      ],
    );
  }

  Widget _results(BuildContext context, AsyncSnapshot<ApiPage> snapshot) {
    final isWaiting = snapshot.connectionState == ConnectionState.waiting;
    final page = isWaiting ? null : snapshot.data;
    if (page == null || page.rows.isEmpty) {
      final text = isWaiting
          ? 'Searching…'
          : snapshot.hasError
          ? errorText(snapshot.error!)
          : 'No villages match.';
      return Padding(padding: const EdgeInsets.all(12), child: MutedText(text));
    }
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.all(4),
      children: [
        for (final village in page.rows) _row(village),
        if (page.total > page.rows.length)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: MutedText(
              'More villages match; type more letters.',
              style: kTextXs,
            ),
          ),
      ],
    );
  }

  Widget _row(dynamic village) {
    final note = widget.noteOf(village);
    return Opacity(
      opacity: note == null ? 1 : 0.6,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: note == null ? () => widget.onAdd(village) : null,
          borderRadius: BorderRadius.circular(kRadiusSm),
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              spacing: 8,
              children: [
                const Icon(LucideIcons.plus, size: 14),
                Expanded(child: Text(village['label'], style: kTextSm)),
                if (note != null) MutedText(note, style: kTextXs),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
