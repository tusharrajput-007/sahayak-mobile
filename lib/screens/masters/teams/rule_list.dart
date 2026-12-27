import 'package:material_ui/material_ui.dart';
import 'package:sahayak_mobile/components/muted_text.dart';
import 'package:sahayak_mobile/screens/masters/teams/teams_constants.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// The auto-notify rules of a team, one per line.
class RuleList extends StatelessWidget {
  final List<dynamic> rules;

  const RuleList(this.rules, {super.key});

  @override
  Widget build(BuildContext context) => rules.isEmpty
      ? const MutedText('Only when picked by hand')
      : Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [for (final rule in rules) _rule(rule)],
        );

  Widget _rule(dynamic rule) {
    final text = Text(rule['text'], style: kTextSm);
    final List<dynamic> districts = rule['districts'];
    if (districts.length <= kMaxRuleDistricts) return text;
    return Tooltip(
      message: districts.map((d) => d['name']).join(', '),
      triggerMode: TooltipTriggerMode.tap,
      child: text,
    );
  }
}
