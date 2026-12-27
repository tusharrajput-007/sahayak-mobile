import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/app_button.dart';
import 'package:sahayak_mobile/components/forms/app_field.dart';
import 'package:sahayak_mobile/components/forms/selects.dart';
import 'package:sahayak_mobile/models/option.dart';
import 'package:sahayak_mobile/screens/masters/widgets/section_title.dart';
import 'package:sahayak_mobile/screens/masters/teams/teams_constants.dart';
import 'package:sahayak_mobile/screens/masters/widgets/lookup_builder.dart';
import 'package:sahayak_mobile/screens/masters/widgets/multi_select.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// When a team is called: for a disaster (or any) from a level on, maybe only in some districts.
class TeamRule {
  final String? disasterId;
  final int minLevel;
  final List<String> districtIds;

  const TeamRule({
    this.disasterId,
    this.minLevel = kDefaultRuleLevel,
    this.districtIds = const [],
  });

  TeamRule.fromJson(Map<String, dynamic> json)
    : disasterId = json['disasterType']?['id'],
      minLevel = json['minLevel'],
      districtIds = [for (final district in json['districts']) district['id']];

  TeamRule copyWith({int? minLevel, List<String>? districtIds}) => TeamRule(
    disasterId: disasterId,
    minLevel: minLevel ?? this.minLevel,
    districtIds: districtIds ?? this.districtIds,
  );

  Map<String, dynamic> toJson() => {
    'disasterTypeId': disasterId,
    'minLevel': minLevel,
    'districtIds': districtIds,
  };
}

class RuleEditor extends StatelessWidget {
  final List<TeamRule> rules;
  final ValueChanged<List<TeamRule>> onChanged;

  /// Disaster types of the saved rules: a disabled one is in no list.
  final List<dynamic> savedDisasters;
  final List<Option> districts;
  final bool hasState;
  final bool isLoadingDistricts;

  const RuleEditor({
    super.key,
    required this.rules,
    required this.onChanged,
    required this.savedDisasters,
    required this.districts,
    required this.hasState,
    required this.isLoadingDistricts,
  });

  void _set(int index, TeamRule rule) => onChanged([...rules]..[index] = rule);

  @override
  Widget build(BuildContext context) => LookupBuilder(
    'disaster-types',
    builder: (rows) {
      final disasters = optionsWithCurrent(rows, [
        ...{for (final type in savedDisasters) type['id']: type}.values,
      ]);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          const SectionTitle(
            'Auto-notify rules',
            'When an operation center opens, the team is pre-selected for notifying if any rule matches. No rules: only picked by hand.',
          ),
          AppButton(
            'Add rule',
            icon: LucideIcons.plus,
            kind: ButtonKind.outline,
            size: ButtonSize.small,
            onPressed: rules.length >= kMaxRules
                ? null
                : () => onChanged([...rules, const TeamRule()]),
          ),
          for (var i = 0; i < rules.length; i++) _rule(context, i, disasters),
        ],
      );
    },
  );

  Widget _rule(BuildContext context, int index, List<Option> disasters) {
    final rule = rules[index];
    final disasterId = rule.disasterId;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: context.colors.border),
        borderRadius: BorderRadius.circular(kRadiusLg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ruleText(
                    disasterId == null
                        ? null
                        : labelOf(disasters, disasterId, unknown: '…'),
                    rule.minLevel,
                    [
                      for (final id in rule.districtIds)
                        labelOf(districts, id, unknown: '…'),
                    ],
                  ),
                  style: kTextSm.medium,
                ),
              ),
              AppIconButton(
                LucideIcons.trash2,
                label: 'Remove rule ${index + 1}',
                onPressed: () => onChanged([...rules]..removeAt(index)),
              ),
            ],
          ),
          _labelled(
            'Disaster',
            AppSelect(
              options: [const Option('', 'Any disaster'), ...disasters],
              value: disasterId ?? '',
              onChanged: (id) => _set(
                index,
                TeamRule(
                  disasterId: id.isEmpty ? null : id,
                  minLevel: rule.minLevel,
                  districtIds: rule.districtIds,
                ),
              ),
            ),
          ),
          _labelled(
            'Minimum level',
            AppSelect(
              options: kRuleLevels,
              value: '${rule.minLevel}',
              onChanged: (level) =>
                  _set(index, rule.copyWith(minLevel: int.parse(level))),
            ),
          ),
          _labelled(
            'Only these districts',
            MultiSelect(
              options: districts,
              values: rule.districtIds,
              enabled: hasState && !isLoadingDistricts,
              placeholder: hasState
                  ? 'Anywhere in the state'
                  : 'Select a state first',
              searchHint: 'Search districts…',
              onChanged: (ids) => _set(index, rule.copyWith(districtIds: ids)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _labelled(String label, Widget child) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [FieldLabel(label), child],
  );
}
