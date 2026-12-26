import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sahayak_mobile/components/app_menu.dart';
import 'package:sahayak_mobile/models/console_frame.dart';
import 'package:sahayak_mobile/services/console.dart';
import 'package:sahayak_mobile/theme/app_colors.dart';
import 'package:sahayak_mobile/theme/app_theme.dart';

/// A warning dot while an outside service (SMS, email, …) has problems; nothing otherwise.
class NetworkStatus extends StatelessWidget {
  const NetworkStatus({super.key});

  @override
  Widget build(BuildContext context) {
    final problems = context.watch<Console>().frame?.network ?? const [];
    if (problems.isEmpty) return const SizedBox();

    final c = context.colors;
    final color = problems.any((p) => p.isDown) ? c.destructive : c.warning;
    return AppMenu(
      width: 288,
      alignEnd: true,
      items: [
        const AppMenuLabel('Outside services with problems'),
        for (final problem in problems) _ProblemRow(problem),
      ],
      builder: (context, toggle) => IconButton(
        tooltip: 'Network status',
        onPressed: toggle,
        icon: Container(
          width: 34,
          height: kControlHeight,
          decoration: BoxDecoration(
            color: c.background,
            border: Border.all(color: color.withValues(alpha: 0.5)),
            borderRadius: BorderRadius.circular(kRadiusMd),
          ),
          child: Center(
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProblemRow extends StatelessWidget {
  final NetworkProblem problem;

  const _ProblemRow(this.problem);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        spacing: 12,
        children: [
          Expanded(child: Text(problem.name, style: kTextSm)),
          Text(
            problem.isDown ? 'Down' : 'Degraded',
            style: kTextSm.medium.colored(
              problem.isDown ? c.destructive : c.warningSoftForeground,
            ),
          ),
        ],
      ),
    );
  }
}
